from datetime import datetime, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import patient_today
from app.core.errors import Conflict, ValidationFailed
from app.medications.inputs import PlanRequest, RevisePlanRequest
from app.medications.plan_lookup import (
    current_version,
    lock_plan,
    next_version_number,
    version_before,
)
from app.medications.plan_versions import (
    add_plan_version,
    normalize_medication_name,
    require_available_name,
)
from app.medications.schedules import load_days
from app.models import (
    MedicationDoseRecord,
    MedicationPlan,
    MedicationPlanVersion,
    MedicationSchedule,
)


def same_definition(
    session: Session,
    version: MedicationPlanVersion,
    body: PlanRequest,
    normalized_name: str,
) -> bool:
    """Return whether a request exactly matches a stored version"""
    fields_match = (
        version.normalized_name == normalized_name
        and version.name == body.name
        and version.strength_value == body.strength_value
        and version.strength_unit == body.strength_unit
        and version.dosage_form == body.dosage_form
        and version.reason_for_use == body.reason_for_use
        and version.instructions == body.instructions
        and version.missed_after_minutes == body.missed_after_minutes
        and version.treatment_starts_on == body.treatment_starts_on
        and version.treatment_ends_on == body.treatment_ends_on
    )
    if not fields_match:
        return False
    schedules = list(
        session.scalars(
            select(MedicationSchedule).where(
                MedicationSchedule.plan_version_id == version.id
            )
        )
    )
    days = load_days(session, schedules)
    stored = {
        (
            schedule.time_of_day,
            schedule.dose_value,
            schedule.dose_unit,
            schedule.instructions,
            schedule.repeat,
            kind,
            day,
        )
        for schedule in schedules
        for kind, values in (
            ("weekday", days[schedule.id].weekdays),
            ("month_day", days[schedule.id].month_days),
            ("interval", _interval(schedule.interval_days)),
        )
        for day in values
    }
    requested = {
        (
            item.time_of_day,
            item.dose_value,
            item.dose_unit,
            item.instructions,
            item.repeat,
            kind,
            day,
        )
        for item in body.schedules
        for kind, values in (
            ("weekday", item.weekdays),
            ("month_day", item.month_days),
            ("interval", _interval(item.interval_days)),
        )
        for day in values
    }
    return stored == requested


def _interval(interval_days: int | None) -> tuple[int, ...]:
    return () if interval_days is None else (interval_days,)


class MedicationPlanRevision:
    """Edits a medicine by adding a version and keeping the old ones"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def revise(
        self,
        circle_id: UUID,
        plan_id: UUID,
        actor_id: UUID,
        body: RevisePlanRequest,
    ) -> MedicationPlan:
        """Edit a medicine"""
        plan, current = self._revisable(circle_id, plan_id, body)
        today = patient_today(
            find_circle(self.session, plan.care_circle_id), self.now
        )
        normalized_name = normalize_medication_name(body.name)
        if same_definition(
            self.session, current, body, normalized_name
        ):
            return plan
        if current.effective_from_on > today:
            previous = version_before(self.session, current)
            current.cancelled_at = self.now
            self.session.flush()
            if previous is None:
                return self._start_again(
                    plan, actor_id, body, normalized_name, today
                )
            previous.effective_until_on = None
            self.session.flush()
            current = previous
        effective_from_on, replaces_today = self._revision_start(
            body, current, today
        )
        require_available_name(
            self.session,
            find_circle(self.session, plan.care_circle_id),
            normalized_name,
            body,
            exclude_plan_id=plan.id,
            effective_from_on=effective_from_on,
        )
        self._end_current(current, effective_from_on, replaces_today)
        self._add_next_version(
            plan, actor_id, body, normalized_name, effective_from_on
        )
        return plan

    def _revisable(self, circle_id, plan_id, body):
        plan = lock_plan(self.session, circle_id, plan_id)
        if plan.stopped_at is not None:
            raise ValidationFailed(
                "A stopped medication cannot be revised.",
                code="medication_stopped",
            )
        current = current_version(self.session, plan.id)
        if current.version_number != body.expected_version_number:
            raise Conflict(code="medication_version_conflict")
        return plan, current

    def _revision_start(self, body, current, today):
        effective_from_on = body.effective_from_on or today
        if effective_from_on < today:
            raise ValidationFailed(
                "A revision cannot start in the past.",
                code="medication_revision_date",
            )
        replaces_today = effective_from_on == current.effective_from_on
        if replaces_today and self._has_doses(current):
            effective_from_on = today + timedelta(days=1)
            replaces_today = False
        if (
            not replaces_today
            and effective_from_on <= current.effective_from_on
        ):
            raise ValidationFailed(
                "A revision must follow the current version.",
                code="medication_revision_date",
            )
        if (
            body.treatment_ends_on is not None
            and body.treatment_ends_on < effective_from_on
        ):
            raise ValidationFailed(
                "A revision cannot start after treatment ends.",
                code="medication_revision_date",
            )
        return effective_from_on, replaces_today

    def _end_current(self, current, effective_from_on, replaces_today):
        if replaces_today:
            current.cancelled_at = self.now
            self.session.flush()
        else:
            current.effective_until_on = effective_from_on

    def _add_next_version(
        self, plan, actor_id, body, normalized_name, effective_from_on
    ):
        add_plan_version(
            self.session,
            plan,
            actor_id,
            body,
            next_version_number(self.session, plan.id),
            normalized_name,
            effective_from_on,
        )

    def _start_again(
        self,
        plan: MedicationPlan,
        actor_id: UUID,
        body: RevisePlanRequest,
        normalized_name: str,
        today,
    ) -> MedicationPlan:
        if body.treatment_starts_on < today:
            raise ValidationFailed(code="medication_start_in_past")
        require_available_name(
            self.session,
            find_circle(self.session, plan.care_circle_id),
            normalized_name,
            body,
            exclude_plan_id=plan.id,
            effective_from_on=body.treatment_starts_on,
        )
        self._add_next_version(
            plan, actor_id, body, normalized_name, body.treatment_starts_on
        )
        return plan

    def _has_doses(self, version: MedicationPlanVersion) -> bool:
        return self.session.scalar(
            select(MedicationDoseRecord.id)
            .join(
                MedicationSchedule,
                MedicationSchedule.id == MedicationDoseRecord.schedule_id,
            )
            .where(MedicationSchedule.plan_version_id == version.id)
            .limit(1)
        ) is not None
