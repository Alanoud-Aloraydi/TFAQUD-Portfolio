from datetime import date

from flask import Blueprint

from app.auth.decorators import current_account_id
from app.care.authz import READERS, RECORDERS, require_circle_role
from app.core.database import transaction
from app.core.errors import NotFound
from app.core.extensions import get_clock
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_query, parse_uuid
from app.medications.dose_inputs import (
    DoseRecordRequest,
    ExtraDoseRequest,
    OccurrenceQuery,
)
from app.medications.dose_queries import MedicationDoseQueries
from app.medications.doses import MedicationDoseService
from app.medications.extra_doses import (
    MedicationExtraDoses,
    extra_doses_between,
)
from app.medications.views import dose_record_response, extra_dose_response
from app.push.attention import skipped_dose_pushes
from app.push.outbox import queue, send_queued
from app.snoozes.queries import attach_snoozes

bp = Blueprint(
    "medication_doses", __name__, url_prefix="/api/v1/circles/<circle_id>"
)


@bp.get("/medication-occurrences")
@require_circle_role(*READERS)
def list_occurrences(circle_id):
    query = parse_query(OccurrenceQuery)
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        doses = MedicationDoseQueries(session, now).occurrences(
            circle, query.from_date, query.to_date, query.plan_uuid
        )
        attach_snoozes(
            session, circle, "dose", doses, query.from_date, query.to_date,
            now,
        )
    return answer({"medication_occurrences": doses})


@bp.put("/medication-dose-records/<schedule_id>/<scheduled_on>")
@require_circle_role(*RECORDERS)
def record_dose(circle_id, schedule_id, scheduled_on):
    """Record one dose as taken or skipped"""
    try:
        dose_date = date.fromisoformat(scheduled_on)
    except (TypeError, ValueError):
        raise NotFound() from None
    body = parse_json_body(DoseRecordRequest)
    circle, actor = parse_uuid(circle_id), current_account_id()
    with transaction() as session:
        service = MedicationDoseService(session, get_clock().now())
        record = service.record(
            circle, parse_uuid(schedule_id), dose_date, actor, body
        )
        result = dose_record_response(session, record)
        if service.created:
            queue(
                session, skipped_dose_pushes(session, circle, record, actor)
            )
    send_queued()
    return answer({"medication_dose_record": result})


@bp.post("/medication-extra-doses")
@require_circle_role(*RECORDERS)
def record_extra_dose(circle_id):
    """Record a dose taken outside the dose times"""
    body = parse_json_body(ExtraDoseRequest)
    with transaction() as session:
        dose = MedicationExtraDoses(session, get_clock().now()).record(
            parse_uuid(circle_id), current_account_id(), body
        )
        result = extra_dose_response(session, dose)
    return answer({"medication_extra_dose": result}, 201)


@bp.get("/medication-extra-doses")
@require_circle_role(*READERS)
def list_extra_doses(circle_id):
    query = parse_query(OccurrenceQuery)
    with transaction() as session:
        doses = extra_doses_between(
            session,
            parse_uuid(circle_id),
            query.from_date,
            query.to_date,
            query.plan_uuid,
        )
    return answer({"medication_extra_doses": doses})
