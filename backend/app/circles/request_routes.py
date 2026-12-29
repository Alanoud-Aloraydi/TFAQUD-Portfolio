from flask import Blueprint

from app.auth.decorators import require_auth
from app.care.authz import CircleRole
from app.care.requests import CircleRequestService
from app.care.work import care_work
from app.circles.inputs import (
    CircleRequestInput,
    CompleteRequestInput,
    RespondInput,
)
from app.circles.request_views import creation_requests_view, sent_request_view
from app.circles.pages import circle_page, save_medical
from app.core.responses import answer
from app.push.messages import (
    circle_ready_push,
    circle_request_push,
    request_answer_push,
    superseded_pushes,
)
from app.push.outbox import queue, send_queued
from app.core.validation import parse_json_body, parse_uuid


bp = Blueprint(
    "creation_requests", __name__, url_prefix="/api/v1/circle-requests"
)

NOT_FOUND = "The circle request does not exist."


@bp.post("")
@require_auth
def send_request():
    """Ask a person to be the patient of a new circle"""
    body = parse_json_body(CircleRequestInput)
    with care_work() as work:
        row = CircleRequestService(work.session, work.now).request_creation(
            work.actor,
            body.addressee,
            body.proposed_app_mode,
        )
        view = sent_request_view(row)
        queue(work.session, [circle_request_push(work.session, row)])
    send_queued()
    return answer({"request": view}, 201)


@bp.get("")
@require_auth
def list_requests():
    """The caller's open sent requests and requests to the caller's number"""
    with care_work() as work:
        view = creation_requests_view(work.session, work.account, work.now)
    return answer(view)


@bp.post("/<request_id>/respond")
@require_auth
def respond(request_id):
    """The patient accepts or declines; accepting does not create the circle"""
    body = parse_json_body(RespondInput)
    with care_work(hide_forbidden=NOT_FOUND) as work:
        row = CircleRequestService(work.session, work.now).respond_creation(
            work.actor, parse_uuid(request_id, "circle request"), body.accept
        )
        view = sent_request_view(row)
        queue(work.session, [request_answer_push(work.session, row)])
    send_queued()
    return answer({"request": view})


@bp.post("/<request_id>/complete")
@require_auth
def complete(request_id):
    """After accepting the patient gives the basic data"""
    body = parse_json_body(CompleteRequestInput)
    with care_work(hide_forbidden=NOT_FOUND) as work:
        request_uuid = parse_uuid(request_id, "circle request")
        requests = CircleRequestService(work.session, work.now)
        circle = requests.complete_creation(
            work.actor,
            request_uuid,
            body.birth_date,
            body.city,
            name=body.name,
            time_zone=body.time_zone,
        )
        save_medical(work, circle.id, body.medical_profile)
        mode = work.account.app_mode
        view = circle_page(work, circle.id, CircleRole.of_patient(mode))
        queue(work.session, [
            circle_ready_push(work.session, request_uuid, circle),
            *superseded_pushes(work.session, requests.superseded_requests),
        ])
    send_queued()
    return answer({"circle": view, "account_app_mode": mode}, 201)


@bp.delete("/<request_id>")
@require_auth
def cancel(request_id):
    """The sender or the patient cancels a request that is not finished"""
    with care_work(hide_forbidden=NOT_FOUND) as work:
        CircleRequestService(work.session, work.now).cancel_creation(
            work.actor, parse_uuid(request_id, "circle request")
        )
    return "", 204
