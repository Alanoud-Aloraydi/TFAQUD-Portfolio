from datetime import date, datetime, time, timedelta
from uuid import UUID

from sqlalchemy import select

from app.core import metrics
from app.core.clock import local_moment, patient_today, patient_zone
from app.core.database import transaction
from app.measurements.task_queries import MeasurementTaskQueries
from app.medications.dose_queries import MedicationDoseQueries
from app.models.appointment import Appointment, visit_name
from app.push.audience import (
    audience_pushes,
    circle_patient,
    occurrence_key,
    read_audience,
)
from app.push.claims import TaskClaim, send_claimed
from app.push.notify import appointment_target, dose_target, measurement_target
from app.push.texts import (
    MISSED_APPOINTMENT_TITLE,
    MISSED_DOSE_TITLE,
    MISSED_MEASUREMENT_TITLE,
    appointment_missed_text,
    dose_missed_text,
    measurement_missed_text,
)
from app.snoozes.queries import put_off_until


def scan_doses(circle_id: UUID, now: datetime) -> None:
    with transaction() as session:
        patient = circle_patient(session, circle_id)
        if patient is None:
            return
        today = patient_today(patient, now)
        occurrences = MedicationDoseQueries(session, now).occurrences(
            circle_id, today, today
        )
        moved = put_off_until(session, circle_id, "dose", today)
        audience = read_audience(session, patient)
    for occurrence in occurrences:
        if (
            occurrence["record"] is not None
            or occurrence["timing_state"] != "missed"
        ):
            continue
        key = occurrence_key(occurrence["schedule_id"], occurrence)
        until = moved.get(key)
        if until is not None and now <= until + timedelta(
            minutes=occurrence["missed_after_minutes"]
        ):
            continue
        claim = TaskClaim(
            "dose_missed",
            occurrence["schedule_id"],
            occurrence["scheduled_on"],
            None,
        )
        if not claim.take(now):
            continue
        metrics.increment("tick.missed_dose")
        medicine = occurrence["name"]
        send_claimed(claim, audience_pushes(
            audience,
            MISSED_DOSE_TITLE,
            "dose_missed",
            lambda name, own, medicine=medicine: dose_missed_text(
                medicine, name=name, own=own, patient=audience.patient_name
            ),
            dose_target(
                circle_id,
                occurrence["schedule_id"],
                occurrence["scheduled_on"],
            ),
        ))


def scan_measurements(circle_id: UUID, now: datetime) -> None:
    with transaction() as session:
        patient = circle_patient(session, circle_id)
        if patient is None:
            return
        today = patient_today(patient, now)
        occurrences = MeasurementTaskQueries(session, now).occurrences(
            circle_id, today, today
        )
        moved = put_off_until(session, circle_id, "measurement", today)
        zone = patient_zone(patient)
        audience = read_audience(session, patient)
    for occurrence in occurrences:
        if occurrence["status"] != "missed":
            continue
        key = occurrence_key(occurrence["plan_version_id"], occurrence)
        until = moved.get(key)
        if until is not None:
            grace = datetime.fromisoformat(
                occurrence["deadline_at"]
            ) - local_moment(
                date.fromisoformat(occurrence["scheduled_on"]),
                time.fromisoformat(occurrence["time_of_day"]),
                zone,
            )
            if now <= until + grace:
                continue
        claim = TaskClaim(
            "measurement_missed",
            occurrence["plan_version_id"],
            occurrence["scheduled_on"],
            occurrence["time_of_day"],
        )
        if not claim.take(now):
            continue
        metrics.increment("tick.missed_measurement")
        reading = occurrence["kind"]
        send_claimed(claim, audience_pushes(
            audience,
            MISSED_MEASUREMENT_TITLE,
            "measurement_missed",
            lambda name, own, reading=reading: measurement_missed_text(
                reading, name=name, own=own, patient=audience.patient_name
            ),
            measurement_target(
                circle_id,
                occurrence["plan_version_id"],
                occurrence["scheduled_on"],
                occurrence["time_of_day"],
            ),
        ))


APPOINTMENT_MISSED_AFTER = timedelta(hours=2)

APPOINTMENT_TOO_LATE = timedelta(hours=12)


def scan_appointments(circle_id: UUID, now: datetime) -> None:
    with transaction() as session:
        patient = circle_patient(session, circle_id)
        if patient is None:
            return
        zone = patient_zone(patient)
        today = patient_today(patient, now)
        appointments = [
            (
                item.id, item.scheduled_on, item.time_of_day,
                visit_name(item.kind, item.other_text),
            )
            for item in session.scalars(
                select(Appointment).where(
                    Appointment.care_circle_id == circle_id,
                    Appointment.status == "scheduled",
                    Appointment.marked_missed.is_(False),
                    Appointment.scheduled_on.between(
                        today - timedelta(days=1), today
                    ),
                )
            )
        ]
        audience = read_audience(session, patient)
    for appointment_id, day, wall_time, visit in appointments:
        missed_at = (
            local_moment(day, wall_time, zone) + APPOINTMENT_MISSED_AFTER
        )
        if not missed_at <= now < missed_at + APPOINTMENT_TOO_LATE:
            continue
        claim = TaskClaim(
            "appointment_missed", str(appointment_id), day.isoformat(), None
        )
        if not claim.take(now):
            continue
        metrics.increment("tick.missed_appointment")
        send_claimed(claim, audience_pushes(
            audience,
            MISSED_APPOINTMENT_TITLE,
            "appointment_missed",
            lambda name, own: appointment_missed_text(
                name=name, own=own, patient=audience.patient_name,
                visit=visit,
            ),
            appointment_target(circle_id, appointment_id),
        ))
