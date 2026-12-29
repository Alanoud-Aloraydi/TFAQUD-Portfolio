from flask import Blueprint, request

from app.auth.decorators import require_auth
from app.care.authz import (
    CircleRole,
    READERS,
    RECORDERS,
    current_circle_role,
    require_circle_role,
)
from app.care.circles import CircleService
from app.care.work import care_work
from app.circles.inputs import (
    CreateOfflineCircleInput,
    CreateSelfCircleInput,
    LeaveCircleInput,
    PatientUpdateInput,
    RenameCircleInput,
)
from app.circles.pages import circle_page, save_medical
from app.core.responses import answer
from app.core.validation import (
    parse_json_body,
    parse_optional_json_body,
    parse_uuid,
)
from app.push.messages import superseded_pushes
from app.push.outbox import queue, send_queued


bp = Blueprint("circles", __name__, url_prefix="/api/v1/circles")


@bp.get("/<circle_id>")
@require_circle_role(*READERS)
def get_circle(circle_id):
    with care_work() as work:
        view = circle_page(
            work, parse_uuid(circle_id, "care circle"), current_circle_role()
        )
    return answer({"circle": view})


@bp.patch("/<circle_id>")
@require_circle_role(*RECORDERS)
def rename_circle(circle_id):
    """The patient's own name for their circle"""
    body = parse_json_body(RenameCircleInput)
    circle = parse_uuid(circle_id, "care circle")
    with care_work() as work:
        CircleService(work.session, work.now).rename_circle(
            work.actor, circle, body.name
        )
        view = circle_page(work, circle, current_circle_role())
    return answer({"circle": view})


@bp.put("/<circle_id>/patient")
@require_circle_role(*RECORDERS)
def update_patient(circle_id):
    body = parse_json_body(PatientUpdateInput)
    circle = parse_uuid(circle_id, "care circle")
    with care_work() as work:
        CircleService(work.session, work.now).update_patient_profile(
            work.actor,
            circle,
            body.birth_date,
            body.city,
            first_name=body.first_name,
            last_name=body.last_name,
            time_zone=body.time_zone,
        )
        view = circle_page(work, circle, current_circle_role())
    return answer({"circle": view})


@bp.post("/<circle_id>/leave")
@require_circle_role(CircleRole.MANAGER, CircleRole.MEMBER)
def leave_circle(circle_id):
    body = parse_optional_json_body(LeaveCircleInput)
    with care_work() as work:
        CircleService(work.session, work.now).leave_circle(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            confirm_delete=body.confirm_delete,
        )
    return "", 204


@bp.delete("/<circle_id>")
@require_circle_role(*RECORDERS)
def delete_circle(circle_id):
    """Delete the circle: ?confirm=true is required (it cannot be undone)"""
    confirm = request.args.get("confirm", "").lower() == "true"
    with care_work() as work:
        CircleService(work.session, work.now).delete_circle(
            work.actor, parse_uuid(circle_id, "care circle"), confirm=confirm
        )
    return "", 204


@bp.post("/self")
@require_auth
def create_self_circle():
    """Self-care: the account is both the patient and the manager"""
    body = parse_json_body(CreateSelfCircleInput)
    with care_work() as work:
        circles = CircleService(work.session, work.now)
        circle = circles.create_self(
            work.actor,
            body.name,
            body.birth_date,
            body.city,
            body.time_zone,
        )
        save_medical(work, circle.id, body.medical_profile)
        view = circle_page(work, circle.id, CircleRole.MANAGER)
        queue(
            work.session,
            superseded_pushes(work.session, circles.superseded_requests),
        )
    send_queued()
    return answer({"circle": view}, 201)


@bp.post("/patient-without-account")
@require_auth
def create_offline_circle():
    """Care for a patient who has no account; the caller manages it"""
    body = parse_json_body(CreateOfflineCircleInput)
    with care_work() as work:
        circle = CircleService(work.session, work.now).create_without_account(
            work.actor,
            body.patient_first_name,
            body.patient_last_name,
            body.birth_date,
            body.city,
            body.time_zone,
        )
        save_medical(work, circle.id, body.medical_profile)
        view = circle_page(work, circle.id, CircleRole.MANAGER)
    return answer({"circle": view}, 201)
