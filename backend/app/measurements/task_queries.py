from datetime import date, datetime, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import local_moment, patient_zone
from app.measurements.plans import plan_times, plan_weekdays
from app.measurements.ranges import patient_codes
from app.measurements.responses import reading_response
from app.models import (
    MeasurementPlan,
    MeasurementPlanVersion,
    MeasurementReading,
)
from app.users.accounts import accounts_by_id


class MeasurementTaskQueries:
    """Works out the reading times of some days"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def occurrences(
        self, circle_id: UUID, start: date, end: date
    ) -> list[dict]:
        """Calculate expected tasks instead of persisting pending rows"""
        circle = find_circle(self.session, circle_id)
        rows = self._versions_in_range(circle, start, end)
        version_ids = [version.id for _, version in rows]
        times = plan_times(self.session, version_ids)
        weekdays = plan_weekdays(self.session, version_ids)
        saved = self._saved_readings(version_ids, start, end)
        context = (
            accounts_by_id(
                self.session,
                {
                    item.recorded_by_account_id
                    for item in saved.values()
                    if item.recorded_by_account_id is not None
                },
            ),
            patient_codes(self.session, circle.id),
        )
        result = self._tasks(
            rows, (start, end), times, weekdays, saved, context,
            patient_zone(circle),
        )
        return sorted(
            result,
            key=lambda item: (item["scheduled_on"], item["time_of_day"]),
        )

    def _tasks(self, rows, days, times, weekdays, saved, context, zone):
        start, end = days
        result = []
        day = start
        while day <= end:
            for plan, version in rows:
                if (
                    day < version.effective_from_on
                    or (
                        version.effective_until_on is not None
                        and day >= version.effective_until_on
                    )
                    or day.isoweekday() not in weekdays[version.id]
                ):
                    continue
                for reading_time in times[version.id]:
                    item = self._occurrence(
                        plan, version, reading_time, day, saved,
                        context, zone,
                    )
                    if item is not None:
                        result.append(item)
            day += timedelta(days=1)
        return result

    def _versions_in_range(self, circle, start: date, end: date) -> list:
        return list(
            self.session.execute(
                select(MeasurementPlan, MeasurementPlanVersion)
                .join(
                    MeasurementPlanVersion,
                    MeasurementPlanVersion.measurement_plan_id
                    == MeasurementPlan.id,
                )
                .where(
                    MeasurementPlan.care_circle_id == circle.id,
                    MeasurementPlanVersion.effective_from_on <= end,
                    (
                        MeasurementPlanVersion.effective_until_on.is_(None)
                        | (MeasurementPlanVersion.effective_until_on > start)
                    ),
                )
            )
        )

    def _saved_readings(self, version_ids, start: date, end: date) -> dict:
        if not version_ids:
            return {}
        readings = self.session.scalars(
            select(MeasurementReading).where(
                MeasurementReading.plan_version_id.in_(version_ids),
                MeasurementReading.scheduled_on.between(start, end),
            )
        )
        return {
            (item.plan_version_id, item.scheduled_on, item.scheduled_time):
            item
            for item in readings
        }

    def _occurrence(
        self, plan, version, reading_time, day, saved, people, zone
    ) -> dict | None:
        scheduled = local_moment(day, reading_time.time_of_day, zone)
        if plan.stopped_at is not None and scheduled >= plan.stopped_at:
            return None
        reading = saved.get((version.id, day, reading_time.time_of_day))
        deadline = scheduled + timedelta(minutes=version.missed_after_minutes)
        if reading is not None:
            status = (
                "skipped"
                if reading.outcome == "skipped"
                else (
                    "read_late" if reading.measured_at > deadline else "read"
                )
            )
        elif self.now < scheduled:
            status = "upcoming"
        elif self.now <= deadline:
            status = "due"
        else:
            status = "missed"
        return {
            "plan_id": str(plan.id),
            "plan_version_id": str(version.id),
            "kind": plan.kind,
            "scheduled_on": day.isoformat(),
            "time_of_day": reading_time.time_of_day.strftime("%H:%M"),
            "deadline_at": deadline.astimezone(zone).isoformat(),
            "status": status,
            "measurement_state": reading_time.measurement_state,
            "reading": (
                reading_response(
                    reading, people[0], codes=people[1],
                    planned=reading_time.measurement_state,
                )
                if reading else None
            ),
        }
