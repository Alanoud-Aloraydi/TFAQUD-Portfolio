from flask import Blueprint, request

from app.auth.decorators import current_account_id
from app.care.authz import READERS, RECORDERS, require_circle_role
from app.core.database import transaction
from app.core.extensions import get_clock
from app.core.responses import answer
from app.core.validation import (
    DateRange,
    parse_json_body,
    parse_query,
    parse_uuid,
)
from app.measurements.inputs import ReadingRequest, parse_date, parse_time
from app.measurements.reading_queries import MeasurementReadingQueries
from app.measurements.readings import MeasurementReadingService
from app.measurements.task_queries import MeasurementTaskQueries
from app.push.attention import unusual_reading_pushes
from app.push.outbox import queue, send_queued
from app.snoozes.queries import attach_snoozes

bp = Blueprint(
    "measurement_readings", __name__, url_prefix="/api/v1/circles/<circle_id>"
)


def _asked_days() -> DateRange:
    return parse_query(DateRange, "invalid_measurement_range")


@bp.get("/measurement-ranges")
@require_circle_role(*READERS)
def list_ranges(circle_id):
    """Read the normal ranges the patient's readings are judged by"""
    with transaction() as session:
        value = MeasurementReadingQueries(session).ranges(
            parse_uuid(circle_id)
        )
    return answer({"measurement_ranges": value})


@bp.get("/measurement-occurrences")
@require_circle_role(*READERS)
def list_occurrences(circle_id):
    """Calculate tasks for at most 35 calendar days"""
    days = _asked_days()
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        values = MeasurementTaskQueries(session, now).occurrences(
            circle, days.from_date, days.to_date
        )
        attach_snoozes(
            session, circle, "measurement", values, days.from_date,
            days.to_date, now,
        )
    return answer({"measurement_occurrences": values})


@bp.get("/measurement-readings")
@require_circle_role(*READERS)
def list_readings(circle_id):
    """Read actual measurements and explicit skips"""
    days = _asked_days()
    with transaction() as session:
        values = MeasurementReadingQueries(session).readings(
            parse_uuid(circle_id), days.from_date, days.to_date
        )
    return answer({"measurement_readings": values})


@bp.get("/measurement-readings/first")
@require_circle_role(*READERS)
def first_reading(circle_id):
    """The patient's first day with a saved reading or skip or null"""
    with transaction() as session:
        day = MeasurementReadingQueries(session).first_reading_on(
            parse_uuid(circle_id)
        )
    return answer({"first_reading_on": day.isoformat() if day else None})


@bp.get("/measurement-readings/export")
@require_circle_role(*READERS)
def export_readings(circle_id):
    """Return saved measurements for an authorized PDF export"""
    with transaction() as session:
        values = MeasurementReadingQueries(session).all_readings(
            parse_uuid(circle_id)
        )
    return answer({"measurement_readings": values})


@bp.post("/measurement-readings")
@require_circle_role(*RECORDERS)
def create_standalone_reading(circle_id):
    """Save a reading taken outside a plan"""
    body = parse_json_body(ReadingRequest)
    circle, actor = parse_uuid(circle_id), current_account_id()
    with transaction() as session:
        reading = MeasurementReadingService(
            session, get_clock().now()
        ).record(circle, actor, body)
        value = MeasurementReadingQueries(session).reading(reading)
        queue(session, unusual_reading_pushes(
            session, circle, reading, value["level"], actor
        ))
    send_queued()
    return answer({"measurement_reading": value}, 201)


@bp.put("/measurement-readings/<plan_version_id>/<scheduled_on>")
@require_circle_role(*RECORDERS)
def record_task(circle_id, plan_version_id, scheduled_on):
    body = parse_json_body(ReadingRequest)
    scheduled_time = parse_time(request.args.get("time"))
    circle, actor = parse_uuid(circle_id), current_account_id()
    with transaction() as session:
        reading = MeasurementReadingService(
            session, get_clock().now()
        ).record(
            circle,
            actor,
            body,
            plan_version_id=parse_uuid(plan_version_id),
            scheduled_on=parse_date(scheduled_on),
            scheduled_time=scheduled_time,
        )
        value = MeasurementReadingQueries(session).reading(reading)
        queue(session, unusual_reading_pushes(
            session, circle, reading, value["level"], actor
        ))
    send_queued()
    return answer({"measurement_reading": value})


@bp.post("/measurement-readings/<reading_id>/follow-up")
@require_circle_role(*RECORDERS)
def follow_up(circle_id, reading_id):
    """Mark an out-of-range reading as reviewed"""
    with transaction() as session:
        reading = MeasurementReadingService(
            session, get_clock().now()
        ).follow_up(parse_uuid(circle_id), parse_uuid(reading_id))
        value = MeasurementReadingQueries(session).reading(reading)
    return answer({"measurement_reading": value})
