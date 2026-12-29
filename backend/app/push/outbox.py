from collections.abc import Iterable
from dataclasses import asdict
from datetime import datetime, timedelta

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.core.background import run_later
from app.core.database import transaction
from app.core.extensions import get_clock, get_push_sender
from app.models import PushOutbox
from app.push.claims import LEASE, next_try
from app.push.notify import Push, deliver
from app.push.sender import PushMessage

BATCH = 50

# After this the news is old and the app itself shows it
KEPT = timedelta(hours=6)


def queue(session: Session, pushes: Iterable[Push | None]) -> None:
    """Keep `pushes` in the transaction of the change they tell about"""
    if not get_push_sender().enabled:
        return
    now = get_clock().now()
    for push in pushes:
        if push is None:
            continue
        for account_id in sorted(set(push.account_ids), key=str):
            session.add(
                PushOutbox(
                    account_id=account_id,
                    message=asdict(push.message),
                    created_at=now,
                    retry_at=now,
                )
            )


def send_queued() -> None:
    """Send what waits soon after the commit"""
    if get_push_sender().enabled:
        run_later(send_waiting)


def send_waiting() -> None:
    now = get_clock().now()
    for row_id, push in _take(now):
        _settle(row_id, deliver(push), get_clock().now())


def _take(now: datetime) -> list[tuple]:
    with transaction() as session:
        rows = session.scalars(
            select(PushOutbox)
            .where(PushOutbox.retry_at <= now)
            .order_by(PushOutbox.created_at)
            .limit(BATCH)
            .with_for_update(skip_locked=True)
        ).all()
        for row in rows:
            row.retry_at = now + LEASE
            row.tries += 1
        return [(row.id, _push(row)) for row in rows]


def _push(row: PushOutbox) -> Push:
    target = tuple((name, value) for name, value in row.message["target"])
    message = PushMessage(
        **{**row.message, "target": target, "key": str(row.id)}
    )
    return Push((row.account_id,), message)


def _settle(row_id, sent: bool, now: datetime) -> None:
    with transaction() as session:
        if sent:
            session.execute(delete(PushOutbox).where(PushOutbox.id == row_id))
            return
        row = session.get(PushOutbox, row_id, with_for_update=True)
        if row is not None:
            row.retry_at = next_try(now, row.tries)
