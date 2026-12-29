from collections import defaultdict
from datetime import date, datetime, timedelta
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import local_moment, patient_zone
from app.medications.doses import first_kept_day
from app.medications.schedules import load_days, timing_state, version_applies
from app.medications.views import occurrence_response
from app.models import (
    MedicationDoseRecord,
    MedicationPlan,
    MedicationPlanVersion,
    MedicationSchedule,
)
from app.users.accounts import accounts_by_id


def build_occurrences(
    rows,
    days,
    records,
    accounts,
    from_date: date,
    to_date: date,
    now: datetime,
    zone: ZoneInfo,
):
    """Build only applicable occurrences selecting the latest version"""
    by_plan = defaultdict(list)
    for row in rows:
        by_plan[row[0].id].append(row)
    result = []
    current = from_date
    while current <= to_date:
        for plan_rows in by_plan.values():
            eligible = [
                row
                for row in plan_rows
                if version_applies(row[1], current)
            ]
            if not eligible:
                continue
            version_number = max(row[1].version_number for row in eligible)
            for plan, version, schedule in eligible:
                if version.version_number != version_number or not days[
                    schedule.id
                ].applies_on(current, version.treatment_starts_on):
                    continue
                scheduled_at = local_moment(
                    current, schedule.time_of_day, zone
                )
                if (
                    plan.stopped_at is not None
                    and scheduled_at >= plan.stopped_at
                ):
                    continue
                record = records.get((schedule.id, current))
                result.append(
                    occurrence_response(
                        plan,
                        version,
                        schedule,
                        current,
                        record,
                        accounts,
                        timing_state(
                            scheduled_at,
                            now,
                            record,
                            version.missed_after_minutes,
                        ),
                    )
                )
        current += timedelta(days=1)
    return sorted(
        result,
        key=lambda item: (
            item["scheduled_on"],
            item["time_of_day"],
            item["name"],
        ),
    )


class MedicationDoseQueries:
    """Works out the doses of some days without storing them"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def occurrences(
        self,
        circle_id: UUID,
        from_date: date,
        to_date: date,
        plan_id: UUID | None = None,
    ) -> list[dict]:
        from_date = max(from_date, first_kept_day(self.now))
        if from_date > to_date:
            return []
        patient = find_circle(self.session, circle_id)
        statement = (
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
                MedicationPlanVersion.treatment_starts_on <= to_date,
                MedicationPlanVersion.cancelled_at.is_(None),
                (
                    MedicationPlanVersion.treatment_ends_on.is_(None)
                    | (
                        MedicationPlanVersion.treatment_ends_on
                        >= from_date
                    )
                ),
            )
        )
        if plan_id is not None:
            statement = statement.where(MedicationPlan.id == plan_id)
        rows = list(self.session.execute(statement))
        schedule_ids = {row[2].id for row in rows}
        days = load_days(self.session, [row[2] for row in rows])
        records = self._records(schedule_ids, from_date, to_date)
        accounts = accounts_by_id(
            self.session,
            {
                record.recorded_by_account_id
                for record in records.values()
                if record.recorded_by_account_id is not None
            },
        )
        return build_occurrences(
            rows, days, records, accounts, from_date, to_date, self.now,
            patient_zone(patient),
        )

    def _records(
        self,
        schedule_ids: set[UUID],
        from_date: date,
        to_date: date,
    ) -> dict[tuple[UUID, date], MedicationDoseRecord]:
        if not schedule_ids:
            return {}
        rows = self.session.scalars(
            select(MedicationDoseRecord).where(
                MedicationDoseRecord.schedule_id.in_(schedule_ids),
                MedicationDoseRecord.scheduled_on.between(
                    from_date, to_date
                ),
            )
        )
        return {(row.schedule_id, row.scheduled_on): row for row in rows}
