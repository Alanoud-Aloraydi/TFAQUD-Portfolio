from flask import Blueprint, request

from app.appointments.inputs import VisitRequest
from app.appointments.visits import (
    AUDIO_TYPE,
    MAX_AUDIO_BYTES,
    VisitService,
    visit_view,
)
from app.auth.decorators import current_account_id
from app.care.authz import CircleRole, READERS, require_circle_role
from app.core.database import transaction
from app.core.errors import ValidationFailed
from app.core.extensions import get_clock
from app.core.protection import uploaded_bytes
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.files.service import tidy_soon
from app.files.support import file_answer


bp = Blueprint(
    "appointment_visits", __name__,
    url_prefix=(
        "/api/v1/circles/<circle_id>/appointments/"
        "<appointment_id>/visit"
    ),
)


@bp.get("/audio")
@require_circle_role(*READERS)
def get_visit_audio(circle_id, appointment_id):
    """The voice note for whoever may read the visit"""
    with transaction() as session:
        file_id = VisitService(session, get_clock().now()).audio_file_id(
            parse_uuid(circle_id), parse_uuid(appointment_id)
        )
        return file_answer(session, file_id)


@bp.put("/audio")
@require_circle_role(CircleRole.MANAGER)
def save_visit_audio(circle_id, appointment_id):
    """Accept a bounded iOS M4A recording for one completed visit"""
    if request.mimetype != AUDIO_TYPE:
        raise ValidationFailed(code="appointment_invalid_audio")
    audio = uploaded_bytes(MAX_AUDIO_BYTES)
    with transaction() as session:
        visit = VisitService(session, get_clock().now()).save_audio(
            parse_uuid(circle_id),
            parse_uuid(appointment_id),
            current_account_id(),
            audio,
        )
        value = visit_view(visit)
    tidy_soon()
    return answer({"visit": value})


@bp.delete("/audio")
@require_circle_role(CircleRole.MANAGER)
def remove_visit_audio(circle_id, appointment_id):
    """Remove a voice note without deleting the visit paper"""
    with transaction() as session:
        visit = VisitService(session, get_clock().now()).remove_audio(
            parse_uuid(circle_id),
            parse_uuid(appointment_id),
            current_account_id(),
        )
        value = visit_view(visit)
    tidy_soon()
    return answer({"visit": value})


@bp.get("")
@require_circle_role(*READERS)
def get_visit(circle_id, appointment_id):
    """Return the visit paper without sending its audio in JSON"""
    with transaction() as session:
        visit = VisitService(session, get_clock().now()).get(
            parse_uuid(circle_id), parse_uuid(appointment_id)
        )
        value = visit_view(visit)
    return answer({"visit": value})


@bp.put("")
@require_circle_role(CircleRole.MANAGER)
def save_visit(circle_id, appointment_id):
    """Save the written fields for an attended appointment"""
    body = parse_json_body(VisitRequest)
    with transaction() as session:
        visit = VisitService(session, get_clock().now()).save_text(
            parse_uuid(circle_id),
            parse_uuid(appointment_id),
            current_account_id(),
            body.summary,
            body.recommendations,
            body.follow_up,
        )
        value = visit_view(visit)
    return answer({"visit": value})
