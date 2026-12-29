from datetime import date

from app.care.circles import CircleService
from app.demo_data.builder import DemoBuilder
from app.demo_data.history import DemoHistory
from app.demo_data.story import EVERY_DAY, dose_at, medicine
from app.medical.contacts import EmergencyContactService
from app.models import CareCircle


class DemoMother:
    """Her circle medicines and measurements"""

    def __init__(self, demo: DemoBuilder):
        self.demo = demo
        self.history = DemoHistory(demo)

    def circle(self, lina) -> CareCircle:
        care = CircleService(self.demo.session, self.demo.at(-60))
        mother = care.create_without_account(
            lina.id,
            "نورة",
            "العتيبي",
            date(1956, 8, 3),
            "الرياض",
        )
        self.demo.medical(
            lina,
            mother,
            {
                "blood_type": "A+",
                "conditions": {
                    "status": "listed",
                    "codes": ["diabetes", "hypertension"],
                },
                "allergies": {
                    "status": "listed",
                    "medication": ["penicillin"],
                    "food": [],
                },
            },
        )
        contacts = EmergencyContactService(self.demo.session)
        contacts.add_contact(
            lina.id, mother.id, "محمد العتيبي", "son", None, "+966500000011"
        )
        contacts.add_contact(
            lina.id, mother.id, "ريم العتيبي", "daughter", None,
            "+966500000012",
        )
        return mother

    def measurements(self, lina, mother) -> None:
        self.demo.measure(lina, mother, {
            "kind": "blood_pressure",
            "times": [
                {"time_of_day": "08:00"},
                {"time_of_day": "20:00"},
            ],
            "weekdays": list(EVERY_DAY),
            "starts_on": self.demo.today,
        })
        self.history.pressure(lina, mother)
        self.demo.measure(lina, mother, {
            "kind": "glucose",
            "times": [
                {"time_of_day": "07:00", "measurement_state": "fasting"},
                {"time_of_day": "14:00", "measurement_state": "after_meal"},
            ],
            "weekdays": list(EVERY_DAY),
            "starts_on": self.demo.today,
        })
        self.history.glucose(lina, mother)
        self.demo.appointment(lina, mother, {
            "specialty": "الغدد الصماء",
            "kind": "follow_up",
            "scheduled_on": self.demo.day(2),
            "time_of_day": "16:30",
            "place": "مستشفى الملك فهد",
            "companion_account_ids": [lina.id],
        })

    def daily(self, lina, mother):
        metformin = medicine(
            "ميتفورمين",
            "500",
            "mg",
            "tablet",
            [
                dose_at("08:00", "1", "tablet", instructions="مع الإفطار"),
                dose_at("20:00", "1", "tablet", instructions="مع العشاء"),
            ],
            self.demo.day(-45),
            reason_for_use="السكري",
        )
        plan = self.demo.create(lina, mother, metformin, self.demo.at(-46))
        later = dict(metformin)
        later["schedules"] = [
            dose_at("08:00", "1", "tablet", instructions="مع الإفطار"),
            dose_at("20:00", "2", "tablet", instructions="مع العشاء"),
        ]
        revise_metformin = (plan, later)

        amlodipine = medicine(
            "أملوديبين",
            "5",
            "mg",
            "tablet",
            [dose_at("09:00", "0.5", "tablet")],
            self.demo.day(-40),
            reason_for_use="ضغط الدم",
        )
        plan = self.demo.create(lina, mother, amlodipine, self.demo.at(-41))
        self.demo.revise(
            lina,
            mother,
            plan,
            1,
            {**amlodipine, "schedules": [dose_at("09:00", "1", "tablet")]},
            self.demo.day(-10),
            self.demo.at(-11),
        )

        self.demo.create(
            lina,
            mother,
            medicine(
                "إنسولين لانتوس",
                "100",
                "unit/mL",
                "injection",
                [dose_at("22:00", "12", "unit", instructions="تحت الجلد")],
                self.demo.day(-30),
                reason_for_use="السكري",
                missed_after_minutes=120,
            ),
            self.demo.at(-31),
        )

        self.demo.create(
            lina,
            mother,
            medicine(
                "شراب الكحة",
                "15",
                "mg/5mL",
                "liquid",
                [
                    dose_at("13:00", "5", "mL"),
                    dose_at("21:00", "5", "mL"),
                ],
                self.demo.day(-3),
                self.demo.day(4),
                reason_for_use="الكحة",
                missed_after_minutes=30,
            ),
            self.demo.at(-4),
        )
        return revise_metformin

    def weekly(self, lina, mother) -> None:
        self.demo.create(
            lina,
            mother,
            medicine(
                "قطرة العين",
                "0.5",
                "%",
                "drops",
                [dose_at("10:00", "2", "drop", days=[7, 2, 4])],
                self.demo.day(-25),
                reason_for_use="جفاف العين",
            ),
            self.demo.at(-26),
        )

        self.demo.create(
            lina,
            mother,
            medicine(
                "فنتولين",
                "100",
                "mcg/dose",
                "inhaler",
                [dose_at("18:00", "2", "puff", days=[1, 3, 5])],
                self.demo.day(-18),
                reason_for_use="ضيق التنفس",
            ),
            self.demo.at(-19),
        )

    def courses(self, lina, mother):
        self.demo.create(
            lina,
            mother,
            medicine(
                "أوميغا 3",
                "1000",
                "mg",
                "capsule",
                [
                    dose_at(
                        "14:00", "1", "capsule", instructions="بعد الغداء"
                    )
                ],
                self.demo.day(7),
            ),
            self.demo.at(0, 8),
        )

        self.demo.create(
            lina,
            mother,
            medicine(
                "سيبروفلوكساسين",
                "500",
                "mg",
                "tablet",
                [
                    dose_at("08:00", "1", "tablet"),
                    dose_at("20:00", "1", "tablet"),
                ],
                self.demo.day(-28),
                self.demo.day(-22),
                reason_for_use="التهاب المسالك",
            ),
            self.demo.at(-29),
        )

        aspirin = self.demo.create(
            lina,
            mother,
            medicine(
                "أسبرين",
                "81",
                "mg",
                "tablet",
                [dose_at("12:00", "1", "tablet")],
                self.demo.day(-35),
                reason_for_use="سيولة الدم",
            ),
            self.demo.at(-36),
        )
        return aspirin
