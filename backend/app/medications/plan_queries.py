from datetime import datetime
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import patient_today
from app.core.errors import NotFound
from app.medications.views import plan_response, schedule_responses
from app.models import (
    MedicationDoseRecord,
    MedicationPlan,
    MedicationPlanVersion,
    MedicationSchedule,
)
from app.users.accounts import accounts_by_id, recorder_response


class MedicationPlanQueries:
    """Reads the medicines of one circle with their history"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def plans(self, circle_id: UUID) -> list[dict]:
        """Every medicine of the circle's patient as the app reads them"""
        patient = find_circle(self.session, circle_id)
        rows = self.session.execute(
            select(MedicationPlan, MedicationPlanVersion)
            .join(
                MedicationPlanVersion,
                MedicationPlanVersion.medication_plan_id
                == MedicationPlan.id,
            )
            .where(
                MedicationPlan.care_circle_id == patient.id,
                MedicationPlanVersion.cancelled_at.is_(None),
            )
        )
        grouped = {}
        for plan, version in rows:
            grouped.setdefault(plan.id, (plan, []))[1].append(version)
        result = [
            self._plan_response(patient, plan, versions)
            for plan, versions in grouped.values()
        ]
        last_records = self._latest_records(patient.id)
        for item in result:
            item["last_record"] = last_records.get(item["id"])
        return sorted(
            result,
            key=lambda item: (
                item["stopped_at"] is not None,
                item["version"]["name"],
                item["id"],
            ),
        )

    def plan(self, circle_id: UUID, plan_id: UUID) -> dict:
        patient = find_circle(self.session, circle_id)
        rows = self.session.execute(
            select(MedicationPlan, MedicationPlanVersion)
            .join(
                MedicationPlanVersion,
                MedicationPlanVersion.medication_plan_id
                == MedicationPlan.id,
            )
            .where(
                MedicationPlan.id == plan_id,
                MedicationPlan.care_circle_id == patient.id,
                MedicationPlanVersion.cancelled_at.is_(None),
            )
        ).all()
        if not rows:
            raise NotFound("The medication plan does not exist.")
        return self._plan_response(
            patient, rows[0][0], [row[1] for row in rows]
        )

    def _plan_response(self, patient, plan, versions) -> dict:
        today = patient_today(patient, self.now)
        active = [v for v in versions if v.effective_from_on <= today]
        version = (
            max(active, key=lambda item: item.version_number)
            if active else min(versions, key=lambda item: item.version_number)
        )
        pending = [
            v for v in versions
            if v.effective_from_on > today and v.id != version.id
        ]
        result = plan_response(plan, version)
        creator_id = plan.created_by_account_id
        editor_id = version.created_by_account_id
        accounts = accounts_by_id(
            self.session,
            {id for id in (creator_id, editor_id) if id is not None},
        )
        result["created_by"] = recorder_response(accounts.get(creator_id))
        result["last_edited_by"] = recorder_response(accounts.get(editor_id))
        result["version"]["schedules"] = schedule_responses(
            self.session, version.id
        )
        result["history"] = []
        for earlier in sorted(versions, key=lambda item: item.version_number):
            if earlier.effective_from_on > today:
                continue
            item = plan_response(plan, earlier)["version"]
            item["schedules"] = schedule_responses(self.session, earlier.id)
            result["history"].append(item)
        if pending:
            future = max(pending, key=lambda item: item.version_number)
            result["pending_version"] = plan_response(
                plan, future
            )["version"]
            result["pending_version"]["schedules"] = schedule_responses(
                self.session, future.id
            )
        return result

    def _latest_records(self, care_circle_id: UUID) -> dict[str, dict]:
        ranked = (
            select(
                MedicationPlan.id.label("plan_id"),
                MedicationDoseRecord.outcome,
                MedicationDoseRecord.scheduled_on,
                MedicationDoseRecord.taken_at,
                MedicationDoseRecord.skip_reason_code,
                MedicationDoseRecord.skip_reason_note,
                MedicationDoseRecord.recorded_by_account_id,
                MedicationSchedule.time_of_day,
                func.row_number().over(
                    partition_by=MedicationPlan.id,
                    order_by=(
                        MedicationDoseRecord.scheduled_on.desc(),
                        MedicationSchedule.time_of_day.desc(),
                        MedicationDoseRecord.recorded_at.desc(),
                    ),
                ).label("position"),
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
            .join(
                MedicationDoseRecord,
                MedicationDoseRecord.schedule_id
                == MedicationSchedule.id,
            )
            .where(MedicationPlan.care_circle_id == care_circle_id)
            .subquery()
        )
        rows = list(self.session.execute(
            select(ranked).where(ranked.c.position == 1)
        ))
        accounts = accounts_by_id(
            self.session,
            {
                row.recorded_by_account_id
                for row in rows
                if row.recorded_by_account_id is not None
            },
        )
        latest = {}
        for row in rows:
            latest[str(row.plan_id)] = {
                "outcome": row.outcome,
                "scheduled_on": row.scheduled_on.isoformat(),
                "time_of_day": row.time_of_day.isoformat(
                    timespec="minutes"
                ),
                "taken_at": (
                    row.taken_at.isoformat() if row.taken_at else None
                ),
                "skip_reason_code": row.skip_reason_code,
                "skip_reason_note": row.skip_reason_note,
                "recorded_by": recorder_response(
                    accounts.get(row.recorded_by_account_id)
                ),
            }
        return latest
