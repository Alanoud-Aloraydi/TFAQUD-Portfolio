from collections.abc import Sequence
from dataclasses import dataclass, replace
from datetime import date, datetime, time, timedelta
from typing import Protocol
from uuid import UUID

from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError

from app.core.background import run_later
from app.core.database import transaction
from app.core.extensions import get_clock, get_push_sender
from app.models import NotificationLog, TaskSnooze
from app.push.notify import Push, deliver

# Longer than one sending takes so two scans never send together
LEASE = timedelta(minutes=2)

FIRST_WAIT = timedelta(seconds=30)

MOST_DOUBLINGS = 6


def next_try(now: datetime, tries: int) -> datetime:
    """When to send again after `tries` failures; the wait doubles"""
    return now + FIRST_WAIT * 2 ** min(tries - 1, MOST_DOUBLINGS)


class Claim(Protocol):
    """One notification that a single scan may send at a time"""

    @property
    def key(self) -> str:
        """The same for every try so the push service drops a repeat"""

    def settle(self, sent: bool, now: datetime) -> None:
        """Close it when sent or leave it for a later scan"""


@dataclass(frozen=True)
class TaskClaim:
    """The reminder or the missed push of one task on one day"""

    kind: str
    target_id: str
    scheduled_on: str
    time_of_day: str | None

    @property
    def key(self) -> str:
        parts = (self.kind, self.target_id, self.scheduled_on)
        return "|".join((*parts, self.time_of_day or ""))

    @property
    def _values(self) -> dict:
        wall = self.time_of_day
        return {
            "kind": self.kind,
            "target_id": UUID(self.target_id),
            "scheduled_on": date.fromisoformat(self.scheduled_on),
            "time_of_day": time.fromisoformat(wall) if wall else None,
        }

    @property
    def _row(self) -> tuple:
        return tuple(
            getattr(NotificationLog, name).is_not_distinct_from(value)
            for name, value in self._values.items()
        )

    def take(self, now: datetime) -> bool:
        """Whether this scan sends it: not sent yet and nobody else is"""
        with transaction() as session:
            try:
                with session.begin_nested():
                    session.add(
                        NotificationLog(
                            **self._values, sent_at=now, retry_at=now + LEASE
                        )
                    )
                return True
            except IntegrityError:
                taken = session.execute(
                    update(NotificationLog)
                    .where(*self._row, NotificationLog.retry_at <= now)
                    .values(
                        retry_at=now + LEASE, tries=NotificationLog.tries + 1
                    )
                )
                return taken.rowcount == 1

    def settle(self, sent: bool, now: datetime) -> None:
        with transaction() as session:
            row = session.scalar(
                select(NotificationLog)
                .where(*self._row, NotificationLog.retry_at.is_not(None))
                .with_for_update()
            )
            if row is None:
                return
            row.retry_at = None if sent else next_try(now, row.tries)
            if sent:
                row.sent_at = now


@dataclass(frozen=True)
class SnoozeClaim:
    """The reminder of a task put off until `remind_at`"""

    snooze_id: UUID
    remind_at: datetime

    @property
    def key(self) -> str:
        return f"snooze|{self.snooze_id}|{self.remind_at.isoformat()}"

    def settle(self, sent: bool, now: datetime) -> None:
        with transaction() as session:
            row = session.scalar(
                select(TaskSnooze)
                .where(
                    TaskSnooze.id == self.snooze_id,
                    # Put off again meanwhile: the new time is not sent yet
                    TaskSnooze.remind_at == self.remind_at,
                    TaskSnooze.notified_at.is_(None),
                )
                .with_for_update()
            )
            if row is None:
                return
            row.retry_at = None if sent else next_try(now, row.tries)
            row.notified_at = now if sent else None


def send_claimed(claim: Claim, pushes: Sequence[Push]) -> None:
    """Send `pushes` soon and settle `claim` by how it went"""
    if not pushes or not get_push_sender().enabled:
        claim.settle(True, get_clock().now())
        return
    run_later(_send, claim, tuple(pushes))


def _send(claim: Claim, pushes: tuple[Push, ...]) -> None:
    results = [
        deliver(replace(push, message=replace(push.message, key=claim.key)))
        for push in pushes
    ]
    claim.settle(all(results), get_clock().now())
