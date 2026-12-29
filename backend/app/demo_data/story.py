from dataclasses import dataclass, field
from datetime import timedelta
from zoneinfo import ZoneInfo

from app.core.clock import DEFAULT_ZONE


EVERY_DAY = [1, 2, 3, 4, 5, 6, 7]

DEMO_ZONE = ZoneInfo(DEFAULT_ZONE)

HISTORY_DAYS = 30

OPEN_WINDOW = timedelta(hours=3)

SKIP_REASONS = (
    "forgotten",
    "unavailable",
    "side_effects",
    "patient_refused",
    "other",
)


@dataclass
class Summary:
    """What was made for the message at the end"""

    circles: list[str] = field(default_factory=list)
    plans: int = 0
    revisions: int = 0
    taken: int = 0
    skipped: int = 0
    open_doses: int = 0


def dose_at(clock, dose, unit, days=EVERY_DAY, instructions=None):
    return {
        "time_of_day": clock,
        "dose_value": dose,
        "dose_unit": unit,
        "weekdays": list(days),
        "instructions": instructions,
    }


def medicine(name, strength, unit, form, schedules, starts, ends=None, **more):
    """One demo medicine in the shape the medicine request takes"""
    return {
        "name": name,
        "strength_value": strength,
        "strength_unit": unit,
        "dosage_form": form,
        "treatment_starts_on": starts,
        "treatment_ends_on": ends,
        "schedules": schedules,
        **more,
    }
