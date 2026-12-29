from datetime import date, datetime, time, timedelta

from sqlalchemy.orm import Session

from app.appointments.inputs import AppointmentRequest
from app.appointments.service import AppointmentService
from app.demo_data.people import DEMO_ACCOUNTS, demo_email
from app.demo_data.story import DEMO_ZONE, Summary
from app.legal.policy import POLICY_VERSION
from app.measurements.inputs import (
    PlanRequest as MeasurementPlanRequest,
    ReadingRequest,
)
from app.measurements.plans import MeasurementPlanService
from app.measurements.readings import MeasurementReadingService
from app.medical.inputs import MedicalProfileInput
from app.medical.profile import MedicalProfileService
from app.medications.inputs import PlanRequest, RevisePlanRequest
from app.medications.plan_revision import MedicationPlanRevision
from app.medications.plans import MedicationPlanService
from app.models import Account, CareCircle, MedicationPlan


class DemoBuilder:
    """Adds demo rows through the real services at a moment of the story"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now.astimezone(DEMO_ZONE)
        self.today = self.now.date()
        self.summary = Summary()

    def day(self, offset: int) -> date:
        """The date `offset` days from today"""
        return self.today + timedelta(days=offset)

    def at(self, offset: int, hour: int = 9, minute: int = 0) -> datetime:
        """Riyadh time on the day `offset` days from today"""
        return datetime.combine(
            self.day(offset), time(hour, minute), tzinfo=DEMO_ZONE
        )

    def clock_in(self, minutes: int) -> str:
        moment = self.now + timedelta(minutes=minutes)
        start = datetime.combine(self.today, time(0, 5), tzinfo=DEMO_ZONE)
        end = datetime.combine(self.today, time(23, 55), tzinfo=DEMO_ZONE)
        moment = min(max(moment, start), end)
        return f"{moment.hour:02d}:{moment.minute - moment.minute % 5:02d}"

    def visit_in(self, minutes: int) -> tuple[int, str]:
        clock = self.clock_in(minutes)
        hour, minute = (int(part) for part in clock.split(":"))
        today = datetime.combine(
            self.today, time(hour, minute), tzinfo=DEMO_ZONE
        )
        if today >= self.now:
            return 0, clock
        moment = self.now + timedelta(minutes=minutes)
        return 1, f"{moment.hour:02d}:{moment.minute - moment.minute % 5:02d}"

    def accounts(self) -> list[Account]:
        """Make the demo accounts (Lina Sara and Khaled)"""
        rows = [
            Account(
                email=demo_email(name),
                username=f"demo_{name}",
                policy_version=POLICY_VERSION,
                policy_accepted_at=self.now,
                first_name=first,
                last_name=last,
                display_name=display,
                birth_date=birth_date,
                city=city,
            )
            for name, first, last, display, birth_date, city in DEMO_ACCOUNTS
        ]
        self.session.add_all(rows)
        self.session.flush()
        return rows

    def medical(self, actor: Account, circle: CareCircle, profile: dict):
        """Fill a demo patient's medical profile"""
        MedicalProfileService(self.session).update_profile(
            actor.id,
            circle.id,
            MedicalProfileInput.model_validate(profile).to_update(),
        )

    def create(self, actor, circle, body, when) -> MedicationPlan:
        """Add a demo medicine as added at `when`"""
        plan = MedicationPlanService(self.session, when).create(
            circle.id, actor.id, PlanRequest.model_validate(body)
        )
        self.summary.plans += 1
        return plan

    def revise(self, actor, circle, plan, version, body, effective, when):
        """Edit a demo medicine as edited at `when` from `effective` on"""
        MedicationPlanRevision(self.session, when).revise(
            circle.id,
            plan.id,
            actor.id,
            RevisePlanRequest.model_validate(
                {
                    **body,
                    "expected_version_number": version,
                    "effective_from_on": effective,
                }
            ),
        )
        self.summary.revisions += 1

    def measure(self, actor, circle, body) -> None:
        """Add a demo measurement plan"""
        MeasurementPlanService(self.session, self.now).create(
            circle.id, actor.id, MeasurementPlanRequest.model_validate(body)
        )

    def reading(self, actor, circle, body) -> None:
        """Record one demo reading at the moment the body names"""
        MeasurementReadingService(self.session, self.now).record(
            circle.id, actor.id, ReadingRequest.model_validate(body)
        )

    def appointment(self, actor, circle, body) -> None:
        """Add a demo appointment"""
        AppointmentService(self.session, self.now).create(
            circle.id, actor.id, AppointmentRequest.model_validate(body)
        )
