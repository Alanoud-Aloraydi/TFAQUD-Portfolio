from uuid import UUID

from sqlalchemy import update
from sqlalchemy.orm import Session

from app.models import AccountSession


def keep_subscription(
    session: Session,
    session_id: UUID,
    subscription_id: UUID,
    server_reminders: bool,
) -> None:
    """Give the phone to this session only"""
    session.execute(
        update(AccountSession)
        .where(
            AccountSession.push_subscription_id == subscription_id,
            AccountSession.id != session_id,
        )
        .values(push_subscription_id=None)
    )
    session.execute(
        update(AccountSession)
        .where(AccountSession.id == session_id)
        .values(
            push_subscription_id=subscription_id,
            server_reminders=server_reminders,
        )
    )
