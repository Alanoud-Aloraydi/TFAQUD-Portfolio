from dataclasses import dataclass
from datetime import date, datetime, time
from uuid import UUID

from sqlalchemy.orm import Session

from app.measurements.task_queries import MeasurementTaskQueries
from app.medications.dose_queries import MedicationDoseQueries


_ANSWERED = {"read", "read_late", "skipped"}


@dataclass(frozen=True)
class Task:
    """A dose or a reading time that can be put off"""

    subject: str
    time_of_day: time
    answered: bool


def find_task(
    session: Session,
    now: datetime,
    circle_id: UUID,
    task: str,
    task_id: UUID,
    day: date,
    wall_time: time | None,
) -> Task | None:
    """The dose or reading time of that day or None when there is none"""
    if task == "dose":
        return _dose(session, now, circle_id, task_id, day)
    return _reading(session, now, circle_id, task_id, day, wall_time)


def _dose(session, now, circle_id, schedule_id, day) -> Task | None:
    doses = MedicationDoseQueries(session, now).occurrences(
        circle_id, day, day
    )
    for item in doses:
        if item["schedule_id"] == str(schedule_id):
            return Task(
                item["name"],
                time.fromisoformat(item["time_of_day"]),
                item["record"] is not None,
            )
    return None


def _reading(session, now, circle_id, version_id, day, wall_time):
    readings = MeasurementTaskQueries(session, now).occurrences(
        circle_id, day, day
    )
    wanted = (str(version_id), wall_time.strftime("%H:%M"))
    for item in readings:
        if (item["plan_version_id"], item["time_of_day"]) == wanted:
            return Task(
                item["kind"],
                time.fromisoformat(item["time_of_day"]),
                item["status"] in _ANSWERED,
            )
    return None
