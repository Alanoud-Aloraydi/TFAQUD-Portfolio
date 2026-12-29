import random
from datetime import date, datetime, time, timedelta
from uuid import UUID
from zoneinfo import ZoneInfo

from app.demo_data.builder import DemoBuilder
from app.demo_data.story import HISTORY_DAYS, OPEN_WINDOW, SKIP_REASONS
from app.medications.dose_inputs import DoseRecordRequest
from app.medications.doses import MedicationDoseService
from app.medications.dose_queries import MedicationDoseQueries
from app.models import Account, CareCircle


class DemoHistory:
    """Records the past days of a circle"""

    def __init__(self, demo: DemoBuilder):
        self.demo = demo

    def doses(self, actor: Account, circle: CareCircle) -> None:
        """Record the past doses of a circle as a family would have"""
        queries = MedicationDoseQueries(self.demo.session, self.demo.now)
        start = self.demo.day(-HISTORY_DAYS)
        while start <= self.demo.today:
            end = min(start + timedelta(days=30), self.demo.today)
            for item in queries.occurrences(circle.id, start, end):
                self._record(actor, circle, item)
            start = end + timedelta(days=1)

    def _record(self, actor: Account, circle: CareCircle, item: dict):
        if item.get("record") is not None:
            return
        zone = ZoneInfo(circle.time_zone)
        scheduled_on = date.fromisoformat(item["scheduled_on"])
        due = datetime.combine(
            scheduled_on,
            time.fromisoformat(item["time_of_day"]),
            tzinfo=zone,
        )
        if due > self.demo.now:
            return
        if due > self.demo.now - OPEN_WINDOW:
            self.demo.summary.open_doses += 1
            return
        chance = random.Random(
            f"{item['name']}|{item['scheduled_on']}|{item['time_of_day']}"
        )
        roll = chance.random()
        today = scheduled_on == self.demo.now.astimezone(zone).date()
        if today or roll < 0.80:
            taken_at = due + timedelta(minutes=chance.randint(-10, 45))
            recorded_at = min(
                max(taken_at, due) + timedelta(minutes=3), self.demo.now
            )
            body = {"outcome": "taken", "taken_at": min(taken_at, recorded_at)}
            self.demo.summary.taken += 1
        elif roll < 0.92:
            reason = chance.choice(SKIP_REASONS)
            recorded_at = min(due + timedelta(minutes=45), self.demo.now)
            body = {"outcome": "skipped", "skip_reason_code": reason}
            if reason == "other":
                body["skip_reason_note"] = "كانت نائمة وقت الجرعة"
            self.demo.summary.skipped += 1
        else:
            return
        MedicationDoseService(self.demo.session, recorded_at).record(
            circle.id,
            UUID(item["schedule_id"]),
            scheduled_on,
            actor.id,
            DoseRecordRequest.model_validate(body),
        )

    def pressure(self, actor, circle, days: int = 24) -> None:
        for offset in range(-days, 0):
            swing = (offset * 7) % 11
            high = offset % 8 == 0
            for hour, lift in ((8, 6), (20, 0)):
                systolic = 118 + swing + lift + (22 if high else 0)
                diastolic = 74 + swing % 7 + (10 if high else 0)
                self.demo.reading(actor, circle, {
                    "kind": "blood_pressure",
                    "outcome": "read",
                    "measured_at": self.demo.at(offset, hour),
                    "systolic_value": systolic,
                    "diastolic_value": diastolic,
                })

    def glucose(self, actor, circle, days: int = 24) -> None:
        """A month of sugar: fasting in the morning after food at noon"""
        for offset in range(-days, 0):
            swing = (offset * 5) % 13
            high = offset % 7 == 0
            self.demo.reading(actor, circle, {
                "kind": "glucose",
                "outcome": "read",
                "measured_at": self.demo.at(offset, 7),
                "glucose_value": 96 + swing + (38 if high else 0),
                "conditions": ["fasting"],
            })
            self.demo.reading(actor, circle, {
                "kind": "glucose",
                "outcome": "read",
                "measured_at": self.demo.at(offset, 14),
                "glucose_value": 138 + swing + (52 if high else 0),
                "conditions": ["after_meal"],
            })
