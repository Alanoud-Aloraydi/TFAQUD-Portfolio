from datetime import date, datetime, timedelta
from uuid import UUID

from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import local_moment, patient_zone
from app.measurements.plans import planned_state
from app.measurements.ranges import all_ranges, patient_codes
from app.measurements.responses import reading_response
from app.models import MeasurementPlanTime, MeasurementReading
from app.users.accounts import accounts_by_id


class MeasurementReadingQueries:
    """Reads the saved readings of one circle and their normal ranges"""

    def __init__(self, session: Session):
        self.session = session

    def ranges(self, circle_id: UUID) -> dict:
        """Return the fixed normal ranges for this patient's conditions"""
        circle = find_circle(self.session, circle_id)
        codes = patient_codes(self.session, circle.id)
        return {
            "conditions": sorted(codes & {"diabetes", "hypertension"}),
            "ranges": all_ranges(codes),
        }

    def readings(self, circle_id: UUID, start: date, end: date) -> list[dict]:
        circle = find_circle(self.session, circle_id)
        zone = patient_zone(circle)
        lower = local_moment(start, datetime.min.time(), zone)
        upper = local_moment(
            end + timedelta(days=1), datetime.min.time(), zone
        )
        return self._responses(
            circle.id,
            or_(
                and_(
                    MeasurementReading.outcome == "read",
                    MeasurementReading.measured_at >= lower,
                    MeasurementReading.measured_at < upper,
                ),
                and_(
                    MeasurementReading.outcome == "skipped",
                    MeasurementReading.scheduled_on.between(start, end),
                ),
            ),
        )

    def all_readings(self, circle_id: UUID) -> list[dict]:
        """Return all saved outcomes for the circle's PDF export"""
        circle = find_circle(self.session, circle_id)
        return self._responses(circle.id)

    def _responses(self, circle_id: UUID, *conditions) -> list[dict]:
        rows = list(
            self.session.execute(
                select(MeasurementReading, MeasurementPlanTime)
                .outerjoin(
                    MeasurementPlanTime,
                    and_(
                        MeasurementPlanTime.plan_version_id
                        == MeasurementReading.plan_version_id,
                        MeasurementPlanTime.time_of_day
                        == MeasurementReading.scheduled_time,
                    ),
                )
                .where(
                    MeasurementReading.care_circle_id == circle_id,
                    *conditions,
                )
                .order_by(MeasurementReading.recorded_at.desc())
            )
        )
        accounts = accounts_by_id(
            self.session,
            {
                reading.recorded_by_account_id
                for reading, _ in rows
                if reading.recorded_by_account_id is not None
            },
        )
        codes = patient_codes(self.session, circle_id)
        return [
            reading_response(
                reading, accounts, codes=codes,
                planned=time.measurement_state if time else None,
            )
            for reading, time in rows
        ]

    def reading(self, reading: MeasurementReading) -> dict:
        """One reading that was just saved as the lists read it"""
        recorder = reading.recorded_by_account_id
        return reading_response(
            reading,
            accounts_by_id(self.session, {recorder} if recorder else set()),
            codes=patient_codes(self.session, reading.care_circle_id),
            planned=planned_state(self.session, reading),
        )

    def first_reading_on(self, circle_id: UUID) -> date | None:
        """The first day with a saved reading or skip"""
        circle = find_circle(self.session, circle_id)
        mine = MeasurementReading.care_circle_id == circle.id
        measured = self.session.scalar(
            select(func.min(MeasurementReading.measured_at)).where(
                mine, MeasurementReading.outcome == "read"
            )
        )
        skipped = self.session.scalar(
            select(func.min(MeasurementReading.scheduled_on)).where(
                mine, MeasurementReading.outcome == "skipped"
            )
        )
        days = [skipped] if skipped else []
        if measured:
            days.append(measured.astimezone(patient_zone(circle)).date())
        return min(days, default=None)
