from flask import Blueprint

from app.appointments.inputs import (
    AppointmentOutcomeRequest,
    AppointmentRequest,
    AppointmentStatusRequest,
    ReviseAppointmentRequest,
)
from app.appointments.queries import (
    appointment_view,
    appointment_views,
    appointments_for_circle,
    companions_for_circle,
    patient_has_account,
)
from app.appointments.service import AppointmentService
from app.auth.decorators import current_account_id
from app.care.authz import (
    CircleRole,
    READERS,
    RECORDERS,
    current_circle_role,
    require_circle_role,
)
from app.core.database import transaction
from app.core.extensions import get_clock
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.push.attention import cancelled_visit_pushes
from app.push.outbox import queue, send_queued


bp = Blueprint(
    "appointments", __name__, url_prefix="/api/v1/circles/<circle_id>"
)


@bp.get("/appointments")
@require_circle_role(*READERS)
def list_appointments(circle_id):
    """List the selected circle's planned and historical visits"""
    with transaction() as session:
        values = appointments_for_circle(session, parse_uuid(circle_id))
    return answer({"appointments": values})


@bp.get("/appointments/companions")
@require_circle_role(CircleRole.MANAGER, area="appointments")
def list_companions(circle_id):
    circle = parse_uuid(circle_id)
    with transaction() as session:
        values = companions_for_circle(session, circle)
        has_account = patient_has_account(session, circle)
    return answer({"companions": values, "patient_has_account": has_account})


@bp.post("/appointments")
@require_circle_role(CircleRole.MANAGER, area="appointments")
def create_appointment(circle_id):
    """Save a booking: one appointment or one per date of a series"""
    body = parse_json_body(AppointmentRequest)
    with transaction() as session:
        saved = AppointmentService(session, get_clock().now()).create(
            parse_uuid(circle_id), current_account_id(), body
        )
        values = appointment_views(session, saved)
    return answer({"appointment": values[0], "appointments": values}, 201)


@bp.put("/appointments/<appointment_id>")
@require_circle_role(CircleRole.MANAGER, area="appointments")
def revise_appointment(circle_id, appointment_id):
    """Change a scheduled appointment"""
    body = parse_json_body(ReviseAppointmentRequest)
    with transaction() as session:
        appointment = AppointmentService(session, get_clock().now()).revise(
            parse_uuid(circle_id),
            parse_uuid(appointment_id),
            current_account_id(),
            body,
        )
        value = appointment_view(session, appointment)
    return answer({"appointment": value})


@bp.post("/appointments/<appointment_id>/status")
@require_circle_role(*RECORDERS)
def set_appointment_status(circle_id, appointment_id):
    """Record attendance or cancellation explicitly"""
    body = parse_json_body(AppointmentStatusRequest)
    circle, actor = parse_uuid(circle_id), current_account_id()
    with transaction() as session:
        service = AppointmentService(session, get_clock().now())
        appointment = service.set_status(
            circle,
            parse_uuid(appointment_id),
            actor,
            body.status,
            body.expected_updated_at,
            current_circle_role(),
        )
        queue(session, cancelled_visit_pushes(
            session, circle, appointment, actor
        ))
        value = appointment_view(session, appointment)
    send_queued()
    return answer({"appointment": value})


@bp.post("/appointments/<appointment_id>/outcome")
@require_circle_role(CircleRole.MANAGER, area="appointments")
def change_appointment_outcome(circle_id, appointment_id):
    body = parse_json_body(AppointmentOutcomeRequest)
    with transaction() as session:
        service = AppointmentService(session, get_clock().now())
        appointment = service.change_outcome(
            parse_uuid(circle_id),
            parse_uuid(appointment_id),
            current_account_id(),
            body.status,
            body.expected_updated_at,
        )
        value = appointment_view(session, appointment)
    return answer({"appointment": value})
