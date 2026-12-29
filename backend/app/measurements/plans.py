from datetime import date, datetime, timedelta
from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import patient_today
from app.core.errors import Conflict, NotFound, ValidationFailed
from app.measurements.inputs import PlanRequest
from app.models import (
    MeasurementPlan,
    MeasurementPlanTime,
    MeasurementPlanVersion,
    MeasurementPlanWeekday,
    MeasurementReading,
)


def plan_times(
    session: Session, version_ids
) -> dict[UUID, list[MeasurementPlanTime]]:
    """The reading times of each version earliest first"""
    ids = list(version_ids)
    result: dict[UUID, list[MeasurementPlanTime]] = {key: [] for key in ids}
    if ids:
        for item in session.scalars(
            select(MeasurementPlanTime)
            .where(MeasurementPlanTime.plan_version_id.in_(ids))
            .order_by(MeasurementPlanTime.time_of_day)
        ):
            result[item.plan_version_id].append(item)
    return result


def plan_weekdays(session: Session, version_ids) -> dict[UUID, list[int]]:
    """The ISO weekdays of each version Monday first"""
    ids = list(version_ids)
    result: dict[UUID, list[int]] = {key: [] for key in ids}
    if ids:
        for item in session.scalars(
            select(MeasurementPlanWeekday)
            .where(MeasurementPlanWeekday.plan_version_id.in_(ids))
            .order_by(MeasurementPlanWeekday.weekday)
        ):
            result[item.plan_version_id].append(item.weekday)
    return result


def planned_state(
    session: Session, reading: MeasurementReading
) -> str | None:
    """The meal state the plan time of a reading planned if any"""
    if reading.plan_version_id is None or reading.scheduled_time is None:
        return None
    return session.scalar(
        select(MeasurementPlanTime.measurement_state).where(
            MeasurementPlanTime.plan_version_id == reading.plan_version_id,
            MeasurementPlanTime.time_of_day == reading.scheduled_time,
        )
    )


class MeasurementPlanService:
    """Adds changes and stops plans"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def create(
        self, circle_id: UUID, actor_id: UUID, body: PlanRequest
    ) -> MeasurementPlan:
        """Create a plan from its first effective day"""
        circle = find_circle(self.session, circle_id, lock=True)
        if body.starts_on < patient_today(circle, self.now):
            raise ValidationFailed(code="measurement_start_in_past")
        existing = self.session.scalar(
            select(MeasurementPlan.id).where(
                MeasurementPlan.care_circle_id == circle.id,
                MeasurementPlan.kind == body.kind,
                MeasurementPlan.stopped_at.is_(None),
            )
        )
        if existing is not None:
            raise Conflict(code="measurement_active_plan_exists")
        plan = MeasurementPlan(
            care_circle_id=circle.id,
            kind=body.kind,
            created_by_account_id=actor_id,
            created_at=self.now,
        )
        self.session.add(plan)
        self.session.flush()
        self._add_version(plan.id, 1, body.starts_on, body, actor_id)
        return plan

    def stop(
        self, circle_id: UUID, plan_id: UUID, actor_id: UUID
    ) -> MeasurementPlan:
        plan = self._plan(circle_id, plan_id)
        if plan.stopped_at is None:
            plan.stopped_at = self.now
            plan.stopped_by_account_id = actor_id
            self.session.flush()
        return plan

    def _plan(self, circle_id: UUID, plan_id: UUID) -> MeasurementPlan:
        circle = find_circle(self.session, circle_id)
        plan = self.session.scalar(
            select(MeasurementPlan)
            .where(
                MeasurementPlan.id == plan_id,
                MeasurementPlan.care_circle_id == circle.id,
            )
            .with_for_update()
        )
        if plan is None:
            raise NotFound()
        return plan

    def _today(self, care_circle_id: UUID) -> date:
        return patient_today(
            find_circle(self.session, care_circle_id), self.now
        )

    def _add_version(
        self,
        measurement_plan_id: UUID,
        version_number: int,
        effective: date,
        body: PlanRequest,
        actor_id: UUID | None,
    ) -> MeasurementPlanVersion:
        version = MeasurementPlanVersion(
            measurement_plan_id=measurement_plan_id,
            version_number=version_number,
            effective_from_on=effective,
            created_by_account_id=actor_id,
            missed_after_minutes=body.missed_after_minutes,
        )
        self.session.add(version)
        self.session.flush()
        self._add_days_and_times(version.id, body)
        return version

    def _add_days_and_times(
        self, plan_version_id: UUID, body: PlanRequest
    ) -> None:
        self.session.add_all(
            MeasurementPlanWeekday(
                plan_version_id=plan_version_id, weekday=weekday
            )
            for weekday in sorted(body.weekdays)
        )
        self.session.add_all(
            MeasurementPlanTime(
                plan_version_id=plan_version_id,
                time_of_day=item.time_of_day,
                measurement_state=item.measurement_state,
            )
            for item in body.sorted_times
        )
        self.session.flush()

    def revise(
        self, circle_id: UUID, plan_id: UUID, actor_id: UUID, body
    ) -> MeasurementPlan:
        """Change future occurrences without rewriting prior readings"""
        plan = self._plan(circle_id, plan_id)
        if plan.stopped_at is not None or body.kind != plan.kind:
            raise Conflict(code="measurement_plan_changed")
        versions = list(
            self.session.scalars(
                select(MeasurementPlanVersion)
                .where(MeasurementPlanVersion.measurement_plan_id == plan.id)
                .order_by(MeasurementPlanVersion.version_number)
            )
        )
        latest = versions[-1]
        today = self._today(plan.care_circle_id)
        if latest.version_number != body.expected_version_number:
            raise Conflict(code="measurement_plan_changed")
        if latest.effective_from_on > today:
            effective = body.effective_from_on or latest.effective_from_on
            if effective < today:
                raise ValidationFailed(code="measurement_effective_date")
            if len(versions) > 1:
                previous = versions[-2]
                if effective <= previous.effective_from_on:
                    raise ValidationFailed(code="measurement_effective_date")
                previous.effective_until_on = effective
            self._replace(latest, effective, body, actor_id)
            return plan
        effective = body.effective_from_on or today
        if effective == latest.effective_from_on == today:
            if not self._has_readings(latest):
                self._replace(latest, effective, body, actor_id)
                return plan
            effective = today + timedelta(days=1)
        if effective < today or effective <= latest.effective_from_on:
            raise ValidationFailed(code="measurement_effective_date")
        latest.effective_until_on = effective
        self._add_version(
            plan.id, latest.version_number + 1, effective, body, actor_id
        )
        return plan

    def _replace(
        self,
        version: MeasurementPlanVersion,
        effective: date,
        body,
        actor_id: UUID | None = None,
    ) -> None:
        version.effective_from_on = effective
        version.created_by_account_id = actor_id
        version.missed_after_minutes = body.missed_after_minutes
        for model in (MeasurementPlanTime, MeasurementPlanWeekday):
            self.session.execute(
                delete(model).where(model.plan_version_id == version.id)
            )
        self.session.flush()
        self._add_days_and_times(version.id, body)

    def _has_readings(self, version: MeasurementPlanVersion) -> bool:
        return self.session.scalar(
            select(MeasurementReading.id)
            .where(MeasurementReading.plan_version_id == version.id)
            .limit(1)
        ) is not None
