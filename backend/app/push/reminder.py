from collections.abc import Callable, Iterable
from dataclasses import dataclass
from datetime import date, datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import AccountSession
from app.push.audience import Audience
from app.push.claims import TaskClaim
from app.push.notify import Push, Target
from app.push.sender import PushMessage


_PARTS = "\x1f"

SNOOZE_CATEGORY = "tafaqod.reminder"


def _day(day: date) -> str:
    return f"{day.year}-{day.month}-{day.day}"


def dose_payload(
    circle_id: UUID, schedule_id: str, day: date, medicine: str,
    title: str, body: str,
) -> str:
    """A dose's (`doseSnoozeKey`; its subject is the medicine's name)"""
    key = f"{circle_id}|{schedule_id}|{_day(day)}"
    return _PARTS.join((f"dose:{circle_id}", title, body, key, medicine))


def measurement_payload(
    circle_id: UUID, version_id: str, wall_time: str, day: date, kind: str,
    title: str, body: str,
) -> str:
    key = f"{circle_id}|measurement|{version_id}|{wall_time}|{_day(day)}"
    subject = "bp" if kind == "blood_pressure" else kind
    head = f"measurement:{circle_id}"
    return _PARTS.join((head, title, body, key, subject))


def appointment_payload(
    circle_id: UUID, appointment_id: UUID, title: str, body: str
) -> str:
    return f"appointment:{circle_id}@{appointment_id}"


Words = Callable[[str | None, str | None], tuple[str, str]]


@dataclass(frozen=True)
class Reminder:
    """A reminder due at `at`"""

    at: datetime
    claim: TaskClaim
    kind: str
    target: Target
    words: Words
    payload: Callable[[str, str], str]
    snoozable: bool = False
    to: frozenset[UUID] | None = None


def reminder_pushes(
    reminder: Reminder,
    circle_id: UUID,
    audience: Audience,
    listening: set[UUID],
) -> list[Push]:
    pushes = []
    for account_id, name in audience.names.items():
        if account_id not in listening:
            continue
        if reminder.to is not None and account_id not in reminder.to:
            continue
        own = account_id == audience.patient_account_id
        title, body = reminder.words(
            name, None if own else audience.patient_name
        )
        message = PushMessage(
            title,
            body,
            reminder.kind,
            (*reminder.target, ("reminder", reminder.payload(title, body))),
            thread=str(circle_id),
            category=SNOOZE_CATEGORY if reminder.snoozable else None,
        )
        pushes.append(Push((account_id,), message, reminder=True))
    return pushes


def listening(session: Session, accounts: Iterable[UUID]) -> set[UUID]:
    accounts = list(accounts)
    if not accounts:
        return set()
    return set(
        session.scalars(
            select(AccountSession.account_id)
            .where(
                AccountSession.account_id.in_(accounts),
                AccountSession.revoked_at.is_(None),
                AccountSession.server_reminders.is_(True),
                AccountSession.push_subscription_id.is_not(None),
            )
            .distinct()
        )
    )
