"""A push OneSignal did not take is sent later, once, on PostgreSQL."""

from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone

import pytest
from sqlalchemy import func, select

from app.core.clock import ManualClock
from app.core.database import db, transaction
from app.models import PushOutbox
from app.push import RecordingPushSender
from app.push.claims import LEASE, TaskClaim, next_try
from app.push.outbox import KEPT
from app.push.scheduled import run_tick
from app.push.sender import FAILED
from integration_tests.helpers import add_manager, offline_circle
from integration_tests.test_attention_pushes import dose_of, skip
from integration_tests.test_push_api import Phone
from integration_tests.test_snoozes import snooze_dose

DAY = "2026-10-28"


@dataclass
class FlakySender(RecordingPushSender):
    """Refuses pushes while `down`, and keeps the key of every try."""

    down: bool = True
    keys: list = field(default_factory=list)

    def send(self, account_id, message, phones=()):
        self.keys.append((account_id, message.key))
        if self.down:
            return FAILED
        return super().send(account_id, message, phones)


@pytest.fixture(autouse=True)
def close_app_session(database_app):
    """Release the scan's transaction before the next test truncates
    tables."""
    yield
    db.session.remove()


@pytest.fixture
def morning(database_app, monkeypatch):
    """07:00 in Riyadh, with OneSignal out of reach."""
    clock = ManualClock(datetime(2026, 10, 28, 4, tzinfo=timezone.utc))
    monkeypatch.setitem(database_app.extensions, "clock", clock)
    sender = FlakySender()
    monkeypatch.setitem(database_app.extensions, "push_sender", sender)
    return clock, sender


@pytest.fixture
def care(database_app, database, account, morning):
    """Reem and Khaled care for Nora; Metformin is due at 08:00."""
    clock, _ = morning
    reem, khaled = account(name="Reem"), account(name="Khaled")
    circle = offline_circle(database, reem)
    add_manager(database, reem, circle, khaled)
    reem_phone = Phone(database_app, reem, "a").subscribe(
        server_reminders=True
    )
    khaled_phone = Phone(database_app, khaled, "b")
    schedule_id = dose_of(database_app, circle, reem_phone, clock)
    return circle, reem_phone, khaled_phone, schedule_id


def tick(clock, minutes=0):
    clock.advance(minutes=minutes)
    run_tick(clock.now())


def waiting():
    with transaction() as session:
        return session.scalar(select(func.count()).select_from(PushOutbox))


def test_a_reminder_that_failed_comes_with_the_next_scan_once(care, morning):
    clock, pushes = morning
    _, reem, _, _ = care
    tick(clock, minutes=60)
    assert pushes.sent == []

    pushes.down = False
    tick(clock, minutes=1)
    tick(clock, minutes=1)

    [message] = pushes.to(reem.token)
    assert message.kind == "dose_reminder"
    # The same key each time, so OneSignal drops a repeat.
    [(_, first), (_, second)] = pushes.keys
    assert first == second is not None


def test_a_dose_taken_before_the_next_try_is_not_reminded_of(care, morning):
    clock, pushes = morning
    circle, reem, _, schedule_id = care
    tick(clock, minutes=60)
    taken = reem.call(
        "put",
        f"/api/v1/circles/{circle.id}/medication-dose-records/"
        f"{schedule_id}/{DAY}",
        {"outcome": "taken", "taken_at": clock.now().isoformat()},
    )
    assert taken.status_code == 200, taken.json

    pushes.down = False
    tick(clock, minutes=1)

    assert pushes.sent == []


def test_a_missed_dose_is_told_when_the_service_is_back(care, morning):
    clock, pushes = morning
    _, reem, khaled, _ = care
    tick(clock, minutes=180)
    tick(clock, minutes=30)
    assert pushes.sent == []

    pushes.down = False
    tick(clock, minutes=30)
    tick(clock, minutes=30)

    assert [one.kind for one in pushes.to(reem.token)] == ["dose_missed"]
    assert [one.kind for one in pushes.to(khaled.token)] == ["dose_missed"]


def test_a_task_put_off_is_tried_again(care, morning):
    clock, pushes = morning
    circle, reem, khaled, schedule_id = care
    clock.advance(minutes=65)
    answer = snooze_dose(reem, circle, schedule_id)
    assert answer.status_code == 200, answer.json
    tick(clock, minutes=15)
    assert pushes.sent == []

    pushes.down = False
    tick(clock, minutes=1)
    tick(clock, minutes=5)

    [message] = pushes.to(khaled.token)
    assert message.kind == "dose_snoozed"


def test_put_off_again_after_a_failure_it_comes_at_the_new_time(
    care, morning
):
    clock, pushes = morning
    circle, reem, khaled, schedule_id = care
    clock.advance(minutes=65)
    snooze_dose(reem, circle, schedule_id)
    tick(clock, minutes=15)
    snooze_dose(reem, circle, schedule_id, minutes=30)

    pushes.down = False
    tick(clock, minutes=5)
    assert pushes.sent == []
    tick(clock, minutes=25)

    assert len(pushes.to(khaled.token)) == 1


def test_a_skipped_dose_waits_in_the_outbox_until_it_is_told(care, morning):
    clock, pushes = morning
    circle, reem, khaled, schedule_id = care

    answer = skip(reem, circle, schedule_id, skip_reason_code="forgotten")

    assert answer.status_code == 200, answer.json
    assert waiting() == 1
    pushes.down = False
    tick(clock, minutes=1)
    [message] = pushes.to(khaled.token)
    assert message.kind == "dose_skipped"
    assert dict(message.target)["schedule_id"] == schedule_id
    assert waiting() == 0
    [(_, first), (_, second)] = pushes.keys
    assert first == second is not None


def test_old_news_is_dropped(care, morning):
    clock, pushes = morning
    circle, reem, _, schedule_id = care
    skip(reem, circle, schedule_id, skip_reason_code="forgotten")

    clock.advance(seconds=KEPT.total_seconds() + 60)
    tick(clock)

    assert waiting() == 0
    assert pushes.sent == []


def test_a_notification_has_one_sender_until_its_lease_ends(
    database_app, database
):
    now = datetime(2026, 10, 28, 5, tzinfo=timezone.utc)
    claim = TaskClaim(
        "dose_missed", "7b0f0f5e-0000-4000-8000-0000000000a1", DAY, None
    )

    assert claim.take(now) is True
    assert claim.take(now + timedelta(seconds=30)) is False
    # The first sender died: another takes over.
    later = now + LEASE
    assert claim.take(later) is True
    claim.settle(True, later)
    # A late failure of the first sender does not open it again.
    claim.settle(False, later)
    assert claim.take(later + timedelta(days=1)) is False


def test_the_wait_doubles_and_stays_near_half_an_hour():
    now = datetime(2026, 10, 28, 5, tzinfo=timezone.utc)
    waits = [(next_try(now, n) - now).total_seconds() for n in (1, 2, 3, 99)]

    assert waits == [30, 60, 120, 1920]
