from decimal import Decimal
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.medications.schedules import load_days
from app.models import Account, MedicationExtraDose, MedicationSchedule
from app.users.accounts import recorder_response


def plain_number(value: Decimal) -> str:
    """Write a decimal with English digits and no exponent"""
    return format(value.normalize(), "f")


def schedule_responses(session: Session, version_id: UUID) -> list[dict]:
    """Return the schedules of a version each with its repeat and days"""
    schedules = list(
        session.scalars(
            select(MedicationSchedule)
            .where(MedicationSchedule.plan_version_id == version_id)
            .order_by(MedicationSchedule.time_of_day, MedicationSchedule.id)
        )
    )
    days = load_days(session, schedules)
    return [
        {
            "id": str(schedule.id),
            "time_of_day": schedule.time_of_day.isoformat(timespec="minutes"),
            "dose_value": plain_number(schedule.dose_value),
            "dose_unit": schedule.dose_unit,
            "instructions": schedule.instructions,
            "repeat": schedule.repeat,
            "weekdays": sorted(days[schedule.id].weekdays),
            "month_days": sorted(days[schedule.id].month_days),
            "interval_days": schedule.interval_days,
        }
        for schedule in schedules
    ]


def plan_response(plan, version) -> dict:
    """Return the stable plan and one selected version"""
    return {
        "id": str(plan.id),
        "created_at": plan.created_at.isoformat(),
        "stopped_at": (
            plan.stopped_at.isoformat()
            if plan.stopped_at
            else None
        ),
        "version": {
            "version_number": version.version_number,
            "name": version.name,
            "strength_value": plain_number(version.strength_value),
            "strength_unit": version.strength_unit,
            "dosage_form": version.dosage_form,
            "reason_for_use": version.reason_for_use,
            "instructions": version.instructions,
            "missed_after_minutes": version.missed_after_minutes,
            "treatment_starts_on": (
                version.treatment_starts_on.isoformat()
            ),
            "treatment_ends_on": (
                version.treatment_ends_on.isoformat()
                if version.treatment_ends_on
                else None
            ),
            "effective_from_on": version.effective_from_on.isoformat(),
            "effective_until_on": (
                version.effective_until_on.isoformat()
                if version.effective_until_on
                else None
            ),
        },
    }


def occurrence_response(
    plan, version, schedule, day, record, accounts, timing_state
) -> dict:
    """Return one calculated occurrence with its optional outcome"""
    return {
        "plan_id": str(plan.id),
        "schedule_id": str(schedule.id),
        "scheduled_on": day.isoformat(),
        "time_of_day": schedule.time_of_day.isoformat(timespec="minutes"),
        "name": version.name,
        "strength_value": plain_number(version.strength_value),
        "strength_unit": version.strength_unit,
        "dosage_form": version.dosage_form,
        "reason_for_use": version.reason_for_use,
        "dose_value": plain_number(schedule.dose_value),
        "dose_unit": schedule.dose_unit,
        "instructions": schedule.instructions,
        "missed_after_minutes": version.missed_after_minutes,
        "timing_state": timing_state,
        "record": None if record is None else {
            "id": str(record.id),
            "outcome": record.outcome,
            "taken_at": (
                record.taken_at.isoformat() if record.taken_at else None
            ),
            "skip_reason_code": record.skip_reason_code,
            "skip_reason_note": record.skip_reason_note,
            "recorded_at": record.recorded_at.isoformat(),
            "recorded_by": recorder_response(
                accounts.get(record.recorded_by_account_id)
            ),
        },
    }


def _recorder(session: Session, saved) -> dict | None:
    account_id = saved.recorded_by_account_id
    return recorder_response(
        session.get(Account, account_id) if account_id else None
    )


def extra_dose_response(session: Session, dose: MedicationExtraDose) -> dict:
    """The dose with who recorded it (null when their account was deleted)"""
    return {
        "id": str(dose.id),
        "plan_id": str(dose.medication_plan_id),
        "taken_at": dose.taken_at.isoformat(),
        "dose_value": plain_number(dose.dose_value),
        "dose_unit": dose.dose_unit,
        "recorded_at": dose.recorded_at.isoformat(),
        "recorded_by": _recorder(session, dose),
    }


def dose_record_response(session: Session, record) -> dict:
    """Serialize the outcome returned after an idempotent write"""
    return {
        "id": str(record.id),
        "schedule_id": str(record.schedule_id),
        "scheduled_on": record.scheduled_on.isoformat(),
        "outcome": record.outcome,
        "taken_at": (
            record.taken_at.isoformat() if record.taken_at else None
        ),
        "skip_reason_code": record.skip_reason_code,
        "skip_reason_note": record.skip_reason_note,
        "recorded_at": record.recorded_at.isoformat(),
        "recorded_by": _recorder(session, record),
    }
