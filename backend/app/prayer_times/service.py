import json
import re
from datetime import date
from functools import lru_cache
from urllib.error import URLError
from urllib.parse import urlencode
from urllib.request import urlopen
from uuid import UUID

from app.core import metrics
from app.core.cities import find_city
from app.core.clock import patient_today
from app.core.database import transaction
from app.core.errors import NotFound, ServiceUnavailable
from app.core.extensions import get_clock
from app.core.resilience import CircuitBreaker
from app.models import Account, CareCircle

_UMM_AL_QURA = 4
_EGYPT = 5
_EMIRATES = 16

# The method of each country in Aladhan and Egypt's where it has none
_METHODS = {
    "SA": _UMM_AL_QURA,
    "BH": _UMM_AL_QURA,
    "YE": _UMM_AL_QURA,
    "AE": _EMIRATES,
    "OM": _EMIRATES,
    "KW": 9,
    "QA": 10,
    "TN": 18,
    "DZ": 19,
    "MA": 21,
    "JO": 23,
}

_PRAYERS = ("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha")

_breaker = CircuitBreaker("aladhan")

_TIME = re.compile(r"^([01]\d|2[0-3]):[0-5]\d$")


def prayer_times_for(
    city: str | None, zone: str, day: date
) -> dict[str, str]:
    """Return the times of a listed city by its own country's method"""
    place = find_city(city)
    if place is None:
        raise NotFound(code="prayer_city_unknown")
    method = _METHODS.get(place.country, _EGYPT)
    return _fetch_day(
        place.latitude, place.longitude, method, zone, day.isoformat()
    )


# Holds two days of every listed city
@lru_cache(maxsize=1024)
def _fetch_day(
    latitude: float, longitude: float, method: int, zone: str, day: str
) -> dict[str, str]:
    if not _breaker.allow():
        metrics.increment("prayer_times.unavailable")
        raise ServiceUnavailable(code="prayer_times_unavailable")
    formatted = date.fromisoformat(day).strftime("%d-%m-%Y")
    params = urlencode({
        "latitude": latitude,
        "longitude": longitude,
        "method": method,
        "timezonestring": zone,
    })
    url = f"https://api.aladhan.com/v1/timings/{formatted}?{params}"
    try:
        with urlopen(url, timeout=8) as response:
            payload = json.loads(response.read(65537))
        if payload.get("code") != 200:
            raise ValueError("Unexpected provider status")
        data = payload["data"]
        if data["meta"]["method"]["id"] != method:
            raise ValueError("Unexpected calculation method")
        if data["meta"]["timezone"] != zone:
            raise ValueError("Unexpected timetable timezone")
        if data["date"]["gregorian"]["date"] != formatted:
            raise ValueError("Unexpected timetable date")
        times = {name: data["timings"][name] for name in _PRAYERS}
        if not all(isinstance(value, str) and _TIME.fullmatch(value)
                   for value in times.values()):
            raise ValueError("Invalid prayer time")
    except (URLError, OSError, ValueError, KeyError, TypeError) as error:
        _breaker.record_failure()
        metrics.increment("prayer_times.unavailable")
        raise ServiceUnavailable(code="prayer_times_unavailable") from error
    _breaker.record_success()
    return times


def patient_place(circle_id: UUID) -> tuple[str | None, str, date]:
    """Return the city zone and today of a circle's patient"""
    with transaction() as session:
        patient = session.get(CareCircle, circle_id)
        if patient is None:
            raise NotFound(code="circle_not_found")
        holder = (
            session.get(Account, patient.account_id)
            if patient.account_id else patient
        )
        day = patient_today(patient, get_clock().now())
        return holder.city, patient.time_zone, day
