from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Account, CareCircle, CareCircleManager

AREAS = ("medications", "measurements", "appointments")


def patient_leads(session: Session, circle: CareCircle) -> bool:
    if circle.account_id is None:
        return False
    mode = session.scalar(
        select(Account.app_mode).where(Account.id == circle.account_id)
    )
    return mode == "detailed"


def leader_id(session: Session, circle: CareCircle) -> UUID | None:
    if patient_leads(session, circle):
        return circle.account_id
    members = session.scalars(
        select(CareCircleManager.account_id)
        .where(CareCircleManager.care_circle_id == circle.id)
        .order_by(CareCircleManager.created_at, CareCircleManager.account_id)
    ).all()
    if circle.leader_account_id in members:
        return circle.leader_account_id
    return members[0] if members else None


def edit_access(membership: CareCircleManager, leads: bool) -> dict:
    """What one member may edit as the API shows it: the leader all"""
    return {
        area: leads or membership.may_edit(area) for area in AREAS
    }


def access_by_circle(session, account_id: UUID) -> dict:
    access = {}
    for membership in session.scalars(
        select(CareCircleManager).where(
            CareCircleManager.account_id == account_id
        )
    ):
        circle = session.get(CareCircle, membership.care_circle_id)
        leads = leader_id(session, circle) == account_id
        access[membership.care_circle_id] = {
            **edit_access(membership, leads), "leads": leads,
        }
    return access
