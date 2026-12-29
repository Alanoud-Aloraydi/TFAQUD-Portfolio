from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.core.errors import NotFound
from app.models import CareCircleManager


def _membership(account_id: UUID, circle_id: UUID):
    return (
        CareCircleManager.care_circle_id == circle_id,
        CareCircleManager.account_id == account_id,
    )


def remove_membership(
    session: Session, account_id: UUID, circle_id: UUID
) -> bool:
    """Take the account out of the circle and say whether it was in it"""
    removed = session.execute(
        delete(CareCircleManager).where(*_membership(account_id, circle_id))
    )
    return removed.rowcount > 0


def has_other_manager(
    session: Session, account_id: UUID, circle_id: UUID
) -> bool:
    return session.scalar(
        select(
            select(CareCircleManager.id)
            .where(
                CareCircleManager.care_circle_id == circle_id,
                CareCircleManager.account_id != account_id,
            )
            .exists()
        )
    )


def lock_membership(
    session: Session, account_id: UUID, circle_id: UUID
) -> CareCircleManager:
    membership = session.scalar(
        select(CareCircleManager)
        .where(*_membership(account_id, circle_id))
        .with_for_update()
    )
    if membership is None:
        raise NotFound("The circle member does not exist.")
    return membership
