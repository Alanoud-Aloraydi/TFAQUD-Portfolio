import logging
from collections.abc import Iterable
from dataclasses import dataclass
from datetime import date
from uuid import UUID

from sqlalchemy import select, update

from app.core import metrics
from app.core.database import transaction
from app.core.extensions import get_clock, get_push_sender
from app.models import AccountSession
from app.push.sender import NO_DEVICE, PushMessage, SENT

log = logging.getLogger(__name__)


Target = tuple[tuple[str, str], ...]


def dose_target(circle_id: UUID | str, schedule_id, day) -> Target:
    """A dose: its circle its schedule and its day"""
    return (
        ("circle_id", str(circle_id)),
        ("schedule_id", str(schedule_id)),
        ("scheduled_on", _day(day)),
    )


def measurement_target(
    circle_id: UUID | str, version_id, day, time_of_day: str
) -> Target:
    """A reading time: its circle its plan's version its day and time"""
    return (
        ("circle_id", str(circle_id)),
        ("plan_version_id", str(version_id)),
        ("scheduled_on", _day(day)),
        ("time_of_day", time_of_day),
    )


def appointment_target(circle_id: UUID | str, appointment_id) -> Target:
    """A visit: its circle and its id"""
    return (
        ("circle_id", str(circle_id)),
        ("appointment_id", str(appointment_id)),
    )


def circle_target(circle_id: UUID | str) -> Target:
    """A circle opened on its «اليوم»"""
    return (("circle_id", str(circle_id)),)


def request_target(request_id) -> Target:
    """A circle request on the bell"""
    return (("request_id", str(request_id)),)


def invitation_target(invitation_id) -> Target:
    """An invitation on the bell"""
    return (("invitation_id", str(invitation_id)),)


def _day(day) -> str:
    return day.isoformat() if isinstance(day, date) else str(day)


_COUNTERS = {SENT: "push.sent", NO_DEVICE: "push.no_device"}


def send_to_accounts(
    sender,
    accounts: Iterable[UUID],
    message: PushMessage,
    *,
    reminder: bool = False,
) -> bool:
    """Send to every signed in phone; False when one push did not go"""
    query = select(
        AccountSession.account_id, AccountSession.push_subscription_id
    ).where(
        AccountSession.account_id.in_(list(accounts)),
        AccountSession.revoked_at.is_(None),
    )
    if reminder:
        query = query.where(
            AccountSession.server_reminders.is_(True),
            AccountSession.push_subscription_id.is_not(None),
        )
    with transaction() as session:
        live = session.execute(query).all()
    phones: dict[UUID, set[str]] = {}
    for account_id, subscription_id in live:
        known = phones.setdefault(account_id, set())
        if subscription_id is not None:
            known.add(str(subscription_id))
    failed = False
    for account_id in sorted(phones, key=str):
        result = sender.send(str(account_id), message, phones[account_id])
        metrics.increment(_COUNTERS.get(result, "push.failed"))
        failed = failed or result not in _COUNTERS
    deleted: set[str] = set()
    for account_id in sorted(phones, key=str):
        if phones[account_id]:
            deleted |= (
                sender.deleted_apps(str(account_id)) & phones[account_id]
            )
    if deleted:
        sign_out_deleted_apps(deleted)
    return not failed


def sign_out_deleted_apps(subscriptions: set[str]) -> None:
    with transaction() as session:
        signed_out = session.execute(
            update(AccountSession)
            .where(
                AccountSession.push_subscription_id.in_(
                    [UUID(one) for one in subscriptions]
                ),
                AccountSession.revoked_at.is_(None),
            )
            .values(revoked_at=get_clock().now())
        ).rowcount
    if signed_out:
        metrics.increment("session.signed_out_app_deleted", signed_out)
        log.info("Signed out %d session(s) of a deleted app.", signed_out)


@dataclass(frozen=True)
class Push:
    """A message and the accounts it goes to"""

    account_ids: tuple[UUID, ...]
    message: PushMessage
    reminder: bool = False


def deliver(push: Push) -> bool:
    """Send `push`; False when it has to be tried again"""
    try:
        return send_to_accounts(
            get_push_sender(), set(push.account_ids), push.message,
            reminder=push.reminder,
        )
    except Exception:  # noqa: BLE001 - the caller tries again later
        metrics.increment("push.failed")
        log.warning("Push notifications were not sent.", exc_info=True)
        return False
