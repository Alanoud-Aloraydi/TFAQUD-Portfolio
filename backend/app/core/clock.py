from datetime import date, datetime, time, timedelta, timezone
from typing import Protocol, Protocol
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from app.core.errors import ValidationFailed


class Clock(Protocol):
    """Anything with now(): SystemClock or ManualClock"""

    def now(self) -> datetime: ...


class SystemClock:
    """The real time always in UTC"""

    def now(self) -> datetime:
        """The time now in UTC"""
        return datetime.now(timezone.utc)


class ManualClock:
    """A clock that moves only when a test moves it"""

    def __init__(self, start: datetime | None = None):
        self._now = start or datetime(
            2026, 10, 15, 12, 0, 0, tzinfo=timezone.utc
        )

    def now(self) -> datetime:
        """The time the clock was set to"""
        return self._now

    def advance(self, **kwargs) -> None:
        """Move forward: advance(minutes=20) or advance(days=31)"""
        self._now += timedelta(**kwargs)


DEFAULT_ZONE = "Asia/Riyadh"


class Patient(Protocol):
    """Anyone who lives in a time zone"""

    time_zone: str


def is_zone(name: str) -> bool:
    """True when `name` is an IANA zone this server knows"""
    try:
        ZoneInfo(name)
    except (ZoneInfoNotFoundError, ValueError, OSError):
        return False
    return True


def patient_zone(patient: Patient) -> ZoneInfo:
    """The zone where the patient lives with its real DST rules"""
    return ZoneInfo(patient.time_zone)


def patient_today(patient: Patient, now: datetime) -> date:
    """The patient's calendar day at the instant `now`"""
    return now.astimezone(patient_zone(patient)).date()


def latest_today(now: datetime) -> date:
    """The newest calendar day anywhere on Earth at `now` (UTC+14)"""
    return now.astimezone(timezone(timedelta(hours=14))).date()


def local_moment(day: date, time_of_day: time, zone: ZoneInfo) -> datetime:
    """The UTC instant of the wall-clock `time_of_day` on `day` in `zone`"""
    return datetime.combine(day, time_of_day, tzinfo=zone).astimezone(
        timezone.utc
    )


def as_utc(moment: datetime | None) -> datetime | None:
    """`moment` (with its offset) as the same instant in UTC"""
    return moment.astimezone(timezone.utc) if moment is not None else None


YOUNGEST_AGE = 15


def years_before(today: date, years: int) -> date:
    """The same day `years` years back; 28 February for 29 February"""
    try:
        return today.replace(year=today.year - years)
    except ValueError:
        return today.replace(year=today.year - years, day=28)


def require_old_enough(birth_date: date, today: date) -> None:
    if birth_date > years_before(today, YOUNGEST_AGE):
        raise ValidationFailed(
            f"An account holder must be at least {YOUNGEST_AGE} years old.",
            code="too_young",
        )
