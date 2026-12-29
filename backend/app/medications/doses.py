from datetime import date, datetime, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import as_utc, local_moment, patient_today, patient_zone
from app.core.errors import Conflict, NotFound, ValidationFailed
from app.medications.dose_inputs import DoseRecordRequest
from app.medications.schedules import load_days
from app.models import (
    CareCircle,
    MedicationDoseRecord,
    MedicationPlan,
    MedicationPlanVersion,
    MedicationSchedule,
)


DOSES_KEPT_DAYS = 90


def doses_kept_from(now: datetime) -> datetime:
    """The moment before which an extra dose is deleted"""
    return now - timedelta(days=DOSES_KEPT_DAYS)


def first_kept_day(now: datetime) -> date:
    """The first day whose doses are still kept; the days before are deleted"""
    return doses_kept_from(now).date()


class MedicationDoseService:
    """Record one outcome after validating its schedule and date"""

    def __init__(self, session: Session, now):
        self.session = session
        self.now = now
        self.created = False

    def record(
        self,
        circle_id: UUID,
        schedule_id: UUID,
        scheduled_on: date,
        actor_id: UUID,
        body: DoseRecordRequest,
    ) -> MedicationDoseRecord:
        patient = find_circle(self.session, circle_id)
        if scheduled_on > patient_today(patient, self.now):
            raise ValidationFailed(
                "A future dose cannot be recorded.",
                code="future_dose_record",
            )
        if scheduled_on < first_kept_day(self.now):
            raise ValidationFailed(
                "Doses past three months are deleted.", code="dose_too_old"
            )
        if body.taken_at is not None:
            if body.taken_at.tzinfo is None:
                raise ValidationFailed(
                    "The taken time must include an offset.",
                    code="taken_time_offset_required",
                )
            if body.taken_at > self.now:
                raise ValidationFailed(
                    "The taken time cannot be in the future.",
                    code="future_taken_time",
                )
        self._require_occurrence(patient, schedule_id, scheduled_on)
        existing = self.session.scalar(
            select(MedicationDoseRecord)
            .where(
                MedicationDoseRecord.schedule_id == schedule_id,
                MedicationDoseRecord.scheduled_on == scheduled_on,
            )
            .with_for_update()
        )
        if existing is not None:
            if self._same(existing, body):
                return existing
            raise Conflict(code="dose_record_conflict")
        record = MedicationDoseRecord(
            schedule_id=schedule_id,
            scheduled_on=scheduled_on,
            outcome=body.outcome,
            taken_at=as_utc(body.taken_at),
            skip_reason_code=body.skip_reason_code,
            skip_reason_note=body.skip_reason_note,
            recorded_by_account_id=actor_id,
            recorded_at=self.now,
        )
        self.session.add(record)
        self.session.flush()
        self.created = True
        return record

    def _require_occurrence(
        self,
        patient: CareCircle,
        schedule_id: UUID,
        scheduled_on: date,
    ) -> None:
        row = self.session.execute(
            select(
                MedicationPlan,
                MedicationPlanVersion,
                MedicationSchedule,
            )
            .join(
                MedicationPlanVersion,
                MedicationPlanVersion.medication_plan_id
                == MedicationPlan.id,
            )
            .join(
                MedicationSchedule,
                MedicationSchedule.plan_version_id
                == MedicationPlanVersion.id,
            )
            .where(
                MedicationPlan.care_circle_id == patient.id,
                MedicationSchedule.id == schedule_id,
                MedicationPlanVersion.treatment_starts_on <= scheduled_on,
                MedicationPlanVersion.cancelled_at.is_(None),
                (
                    MedicationPlanVersion.treatment_ends_on.is_(None)
                    | (
                        MedicationPlanVersion.treatment_ends_on
                        >= scheduled_on
                    )
                ),
            )
            .with_for_update(of=MedicationPlan)
        ).first()
        if row is None:
            raise NotFound("The scheduled dose does not exist.")
        plan, version, schedule = row
        if not load_days(self.session, [schedule])[schedule.id].applies_on(
            scheduled_on, version.treatment_starts_on
        ):
            raise NotFound("The scheduled dose does not exist.")
        if version.effective_from_on > scheduled_on:
            raise NotFound("The scheduled dose does not exist.")
        if (
            version.effective_until_on is not None
            and version.effective_until_on <= scheduled_on
        ):
            raise NotFound("The scheduled dose does not exist.")
        if (
            plan.stopped_at is not None
            and local_moment(
                scheduled_on, schedule.time_of_day, patient_zone(patient)
            ) >= plan.stopped_at
        ):
            raise NotFound("The scheduled dose does not exist.")

    @staticmethod
    def _same(record, body: DoseRecordRequest) -> bool:
        return (
            record.outcome == body.outcome
            and record.taken_at == body.taken_at
            and record.skip_reason_code == body.skip_reason_code
            and record.skip_reason_note == body.skip_reason_note
        )
