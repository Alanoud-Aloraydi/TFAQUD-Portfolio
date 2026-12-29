from datetime import date, datetime, time, timedelta
from zoneinfo import ZoneInfo

from app.care.circles import CircleService
from app.care.invitations import InvitationService
from app.care.requests import CircleRequestService
from app.core.errors import ValidationFailed
from app.demo_data.builder import DemoBuilder
from app.demo_data.history import DemoHistory
from app.demo_data.mother import DemoMother
from app.demo_data.people import INVITED_EMAIL, REQUEST_DEMO_EMAIL
from app.demo_data.story import (
    Summary,
    dose_at,
    medicine,
)
from app.demo_data.uncle import DemoUncle
from app.medications.plans import MedicationPlanService
from app.models import CareCircle


class DemoStory:
    """Builds the whole story"""

    def __init__(self, demo: DemoBuilder):
        self.demo = demo
        self.history = DemoHistory(demo)
        self.mother = DemoMother(demo)
        self.uncle = DemoUncle(demo)

    def build(self) -> Summary:
        lina, sara, khaled = self.demo.accounts()
        own = self._lina_own(lina)
        mother = self.mother.circle(lina)
        revise_metformin = self.mother.daily(lina, mother)
        self.mother.weekly(lina, mother)
        aspirin = self.mother.courses(lina, mother)
        grandfather = self._grandfather(sara, lina)
        self._waiting(lina, mother)

        MedicationPlanService(self.demo.session, self.demo.at(-3, 15)).stop(
            mother.id, aspirin.id, lina.id
        )
        plan, later = revise_metformin
        self.demo.revise(
            lina, mother, plan, 1, later, self.demo.day(5), self.demo.now
        )

        self.mother.measurements(lina, mother)
        uncle = self.uncle.build(lina, sara, khaled)
        aunt = self._aunt(lina)

        self.history.doses(lina, own)
        self.history.doses(lina, mother)
        self.history.doses(sara, grandfather)
        self.history.doses(lina, uncle)
        self.history.doses(lina, aunt)

        self.demo.summary.circles = [
            "رعايتي",
            "دائرة نورة",
            "دائرة عبدالله",
            "دائرة هدى",
            "دائرة خالد",
        ]
        return self.demo.summary

    def _lina_own(self, lina) -> CareCircle:
        care = CircleService(self.demo.session, self.demo.at(-60))
        own = care.create_self(
            lina.id, "رعايتي", date(1995, 4, 12), "الرياض"
        )
        self.demo.medical(
            lina,
            own,
            {
                "blood_type": "O+",
                "conditions": {"status": "none"},
                "allergies": {"status": "none"},
            },
        )
        self.demo.create(
            lina,
            own,
            medicine(
                "فيتامين د",
                "25",
                "mcg",
                "capsule",
                [dose_at("09:00", "1", "capsule")],
                self.demo.day(-20),
                reason_for_use="نقص فيتامين د",
            ),
            self.demo.at(-21),
        )
        self.demo.create(
            lina,
            own,
            medicine(
                "أوميبرازول",
                "20",
                "mg",
                "capsule",
                [
                    dose_at(
                        "07:00", "1", "capsule", instructions="قبل الإفطار"
                    )
                ],
                self.demo.day(-14),
                reason_for_use="حموضة المعدة",
            ),
            self.demo.at(-15),
        )
        return own

    def _grandfather(self, sara, lina) -> CareCircle:
        recent_care = CircleService(self.demo.session, self.demo.at(-5))
        grandfather = recent_care.create_without_account(
            sara.id,
            "عبدالله",
            "القحطاني",
            date(1948, 1, 20),
            "جدة",
        )
        self.demo.create(
            sara,
            grandfather,
            medicine(
                "وارفارين",
                "5",
                "mg",
                "tablet",
                [dose_at("19:00", "1", "tablet")],
                self.demo.day(-5),
                reason_for_use="سيولة الدم",
            ),
            self.demo.at(-5),
        )
        InvitationService(
            self.demo.session, self.demo.at(-1)
        ).invite_manager(
            sara.id, grandfather.id, lina.username
        )
        return grandfather

    def _waiting(self, lina, mother) -> None:
        sister = InvitationService(
            self.demo.session, self.demo.at(-2)
        ).invite_manager(
            lina.id, mother.id, INVITED_EMAIL
        )
        sister.created_at = sister.last_sent_at

        try:
            CircleRequestService(
                self.demo.session, self.demo.at(-2)
            ).request_creation(
                lina.id, REQUEST_DEMO_EMAIL, "simplified"
            )
        except ValidationFailed as refused:
            if refused.code != "patient_has_circle":
                raise

    def _aunt(self, lina) -> CareCircle:
        care = CircleService(self.demo.session, self.demo.at(-14))
        circle = care.create_without_account(
            lina.id,
            "هدى",
            "العتيبي",
            date(1960, 2, 14),
            "القاهرة",
            time_zone="Africa/Cairo",
        )
        self.demo.create(
            lina,
            circle,
            medicine(
                "ليفوثيروكسين",
                "50",
                "mcg",
                "tablet",
                [dose_at("21:00", "1", "tablet")],
                self.demo.day(-10),
                reason_for_use="الغدة الدرقية",
            ),
            self.demo.at(-11),
        )
        stopped = self.demo.create(
            lina,
            circle,
            medicine(
                "باراسيتامول",
                "500",
                "mg",
                "tablet",
                [dose_at("21:00", "1", "tablet")],
                self.demo.day(-6),
                reason_for_use="الصداع",
            ),
            self.demo.at(-7),
        )
        cairo = ZoneInfo("Africa/Cairo")
        yesterday_evening = datetime.combine(
            self.demo.now.astimezone(cairo).date() - timedelta(days=1),
            time(20, 0),
            tzinfo=cairo,
        )
        MedicationPlanService(self.demo.session, yesterday_evening).stop(
            circle.id, stopped.id, lina.id
        )
        return circle
