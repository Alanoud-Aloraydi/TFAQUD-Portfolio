from datetime import timedelta

from app.care.invitations import InvitationService
from app.care.requests import CircleRequestService
from app.demo_data.builder import DemoBuilder
from app.demo_data.history import DemoHistory
from app.demo_data.story import EVERY_DAY, dose_at, medicine
from app.measurements.inputs import ReadingRequest
from app.measurements.readings import MeasurementReadingService
from app.medical.contacts import EmergencyContactService
from app.models import CareCircle


class DemoUncle:
    """His circle where he uses the simplified mode"""

    def __init__(self, demo: DemoBuilder):
        self.demo = demo
        self.history = DemoHistory(demo)

    def build(self, lina, sara, khaled) -> CareCircle:
        circle = self._circle(lina, sara, khaled)
        self._medicines(lina, circle)
        self._measurements(lina, khaled, circle)
        self._visits(lina, sara, circle)
        return circle

    def _circle(self, lina, sara, khaled) -> CareCircle:
        then = self.demo.at(-10)
        requests = CircleRequestService(self.demo.session, then)
        request = requests.request_creation(
            lina.id, khaled.email, "simplified"
        )
        requests.respond_creation(khaled.id, request.id, True)
        circle = requests.complete_creation(
            khaled.id,
            request.id,
            khaled.birth_date,
            khaled.city,
            name="صحتي",
        )
        invitations = InvitationService(self.demo.session, then)
        invitation = invitations.invite_manager(
            lina.id, circle.id, sara.username
        )
        invitations.respond_invitation(sara.id, invitation.id, True)
        self.demo.medical(
            lina,
            circle,
            {
                "blood_type": "B+",
                "conditions": {
                    "status": "listed",
                    "codes": ["hypertension", "diabetes"],
                },
                "allergies": {
                    "status": "listed",
                    "medication": [],
                    "food": ["tree_nuts"],
                },
            },
        )
        EmergencyContactService(self.demo.session).add_contact(
            lina.id, circle.id, "فهد العتيبي", "son", None, "+966500000021"
        )
        return circle

    def _medicines(self, lina, circle) -> None:
        week = self.demo.day(-7)
        medicines = (
            (
                "أملوديبين", "5", "mg",
                dose_at(self.demo.clock_in(-240), "1", "tablet"),
                "الضغط",
            ),
            (
                "ميتفورمين", "500", "mg",
                dose_at(
                    self.demo.clock_in(-40), "1", "tablet",
                    instructions="مع الأكل",
                ),
                "السكر",
            ),
            (
                "أتورفاستاتين", "20", "mg",
                dose_at(
                    self.demo.clock_in(45), "1", "tablet",
                    instructions="بعد العشاء",
                ),
                "الكوليسترول",
            ),
            (
                "فيتامين ب12", "1000", "mcg",
                {
                    **dose_at("21:00", "1", "tablet"),
                    "repeat": "monthly",
                    "weekdays": [],
                    "month_days": [min(self.demo.today.day, 28)],
                },
                "نقص فيتامين ب12",
            ),
            (
                "أسبرين", "81", "mg",
                {
                    **dose_at("08:00", "1", "tablet"),
                    "repeat": "interval",
                    "weekdays": [],
                    "interval_days": 2,
                },
                "حماية القلب",
            ),
        )
        for name, strength, unit, schedule, reason in medicines:
            self.demo.create(
                lina,
                circle,
                medicine(
                    name, strength, unit, "tablet", [schedule], week,
                    reason_for_use=reason,
                ),
                self.demo.at(-8),
            )

    def _measurements(self, lina, khaled, circle) -> None:
        self.demo.measure(lina, circle, {
            "kind": "blood_pressure",
            "times": [{"time_of_day": self.demo.clock_in(20)}],
            "weekdays": list(EVERY_DAY),
            "starts_on": self.demo.today,
        })
        self.demo.measure(lina, circle, {
            "kind": "glucose",
            "times": [
                {"time_of_day": "07:00", "measurement_state": "fasting"},
                {
                    "time_of_day": self.demo.clock_in(90),
                    "measurement_state": "after_meal",
                },
            ],
            "weekdays": list(EVERY_DAY),
            "starts_on": self.demo.today,
        })
        self.history.glucose(khaled, circle)
        MeasurementReadingService(self.demo.session, self.demo.now).record(
            circle.id,
            khaled.id,
            ReadingRequest.model_validate({
                "kind": "glucose",
                "outcome": "read",
                "measured_at": self.demo.now - timedelta(hours=1),
                "glucose_value": 135,
                "conditions": ["after_meal"],
            }),
        )

    def _visits(self, lina, sara, circle) -> None:
        visits = (
            (
                *self.demo.visit_in(180), "عيادة القلب", "follow_up",
                "مستشفى الملك فيصل التخصصي", [lina.id],
            ),
            (1, "10:00", "مختبر المستشفى", "test", "مختبر البرج", [sara.id]),
            (5, "11:30", "عيادة العيون", "remote", None, [lina.id, sara.id]),
        )
        for day, clock, specialty, kind, place, going in visits:
            self.demo.appointment(lina, circle, {
                "specialty": specialty,
                "kind": kind,
                "scheduled_on": self.demo.day(day),
                "time_of_day": clock,
                "place": place,
                "remote_method": "video" if kind == "remote" else None,
                "companion_account_ids": going,
            })
