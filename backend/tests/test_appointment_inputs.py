from datetime import date, time, timedelta

import pytest
from pydantic import ValidationError

from app.appointments.inputs import AppointmentRequest


def _visit(**changes) -> dict:
    return {
        "kind": "follow_up",
        "specialty": "عيادة الغدد",
        "scheduled_on": date(2026, 12, 5),
        "time_of_day": time(10, 30),
        "place": "مستشفى الملك فهد",
        **changes,
    }


def test_one_visit_books_no_series():
    assert AppointmentRequest(**_visit()).also_on == []


def test_a_booking_carries_the_other_dates():
    body = AppointmentRequest(
        **_visit(also_on=[date(2027, 1, 9), date(2027, 3, 14)])
    )

    assert body.scheduled_on == date(2026, 12, 5)
    assert body.also_on == [date(2027, 1, 9), date(2027, 3, 14)]


def test_a_date_cannot_be_booked_twice():
    with pytest.raises(ValidationError):
        AppointmentRequest(
            **_visit(also_on=[date(2027, 1, 9), date(2027, 1, 9)])
        )
    with pytest.raises(ValidationError):
        AppointmentRequest(**_visit(also_on=[date(2026, 12, 5)]))


def test_a_booking_has_an_end():
    many = [date(2027, 1, 1) + timedelta(days=n) for n in range(23)]
    assert AppointmentRequest(**_visit(also_on=many))
    with pytest.raises(ValidationError):
        AppointmentRequest(
            **_visit(also_on=[*many, date(2027, 6, 1)])
        )


def test_the_reminder_lead_is_five_minutes_to_six_hours():
    assert AppointmentRequest(**_visit()).reminder_lead_minutes == 60
    for minutes in (5, 45, 360):
        body = AppointmentRequest(**_visit(reminder_lead_minutes=minutes))
        assert body.reminder_lead_minutes == minutes
    for minutes in (4, 361):
        with pytest.raises(ValidationError):
            AppointmentRequest(**_visit(reminder_lead_minutes=minutes))
