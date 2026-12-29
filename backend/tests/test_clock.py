from datetime import date, datetime, time, timedelta, timezone
from types import SimpleNamespace

import pytest

from app.core.clock import (
    DEFAULT_ZONE,
    as_utc,
    is_zone,
    latest_today,
    local_moment,
    patient_today,
    patient_zone,
)
from app.medications.schedules import timing_state

LONDON = SimpleNamespace(time_zone="Europe/London")
RIYADH = SimpleNamespace(time_zone=DEFAULT_ZONE)
AUCKLAND = SimpleNamespace(time_zone="Pacific/Auckland")


@pytest.mark.parametrize(
    "name, known",
    [
        ("Asia/Riyadh", True),
        ("Europe/London", True),
        ("America/St_Johns", True),
        ("UTC+3", False),
        ("", False),
        ("Mars/Olympus", False),
        ("../etc/passwd", False),
        ("America", False),
    ],
)
def test_only_iana_zones_are_zones(name, known):
    assert is_zone(name) is known


def test_the_day_is_the_patients_own():
    now = datetime(2026, 10, 15, 22, 30, tzinfo=timezone.utc)

    assert patient_today(LONDON, now) == date(2026, 10, 15)
    assert patient_today(RIYADH, now) == date(2026, 10, 16)
    assert patient_today(AUCKLAND, now) == date(2026, 10, 16)
    assert patient_zone(LONDON).key == "Europe/London"


def test_a_dose_keeps_its_wall_clock_time_across_dst():
    before = local_moment(date(2026, 3, 28), time(8), patient_zone(LONDON))
    after = local_moment(date(2026, 3, 29), time(8), patient_zone(LONDON))

    assert before == datetime(2026, 3, 28, 8, tzinfo=timezone.utc)
    assert after == datetime(2026, 3, 29, 7, tzinfo=timezone.utc)
    assert after - before == timedelta(hours=23)


def test_a_time_skipped_by_dst_lands_an_hour_later():
    moment = local_moment(date(2026, 3, 29), time(1, 30), patient_zone(LONDON))

    assert moment == datetime(2026, 3, 29, 1, 30, tzinfo=timezone.utc)
    assert moment.astimezone(patient_zone(LONDON)).hour == 2


def test_minutes_after_a_dose_are_real_minutes_in_the_repeated_hour():
    scheduled = local_moment(
        date(2026, 10, 25), time(1, 30), patient_zone(LONDON)
    )

    def state(minutes):
        return timing_state(
            scheduled, scheduled + timedelta(minutes=minutes), None, 30
        )

    assert scheduled == datetime(2026, 10, 25, 0, 30, tzinfo=timezone.utc)
    assert state(-1) == "upcoming"
    assert state(14) == "due"
    assert state(29) == "late"
    assert state(30) == "missed"


def test_latest_today_is_the_day_at_utc_plus_14():
    now = datetime(2026, 10, 15, 9, 59, tzinfo=timezone.utc)

    assert latest_today(now) == date(2026, 10, 15)
    assert latest_today(now + timedelta(minutes=1)) == date(2026, 10, 16)


def test_a_sent_time_is_saved_as_the_same_instant_in_utc():
    sent = datetime(2026, 11, 11, 0, 18, tzinfo=timezone(timedelta(hours=3)))
    saved = as_utc(sent)
    assert saved == sent
    assert saved.isoformat() == "2026-11-10T21:18:00+00:00"
    assert as_utc(None) is None
