from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Account, CareCircle

SHARED_PREFIX = "دائرة"

OWN_NAME_DEFAULT = "دائرتي"


def shared_name(person_name: str | None) -> str:
    """«دائرة» and the name as everyone but the patient sees the circle"""
    name = (person_name or "").strip()
    return f"{SHARED_PREFIX} {name}" if name else SHARED_PREFIX


def account_name(account: Account | None) -> str | None:
    if account is None:
        return None
    return account.display_name or account.first_name


def name_for(
    viewer: UUID,
    *,
    own_name: str | None,
    patient_account_id: UUID | None,
    patient_account_name: str | None,
    patient_first_name: str | None,
) -> str:
    """The circle's name as `viewer` sees it"""
    if patient_account_id is None:
        return own_name or shared_name(patient_first_name)
    if patient_account_id == viewer:
        return own_name
    return shared_name(patient_account_name)


def circle_name(session: Session, circle_id: UUID, viewer: UUID) -> str:
    """Read one circle's name for `viewer`"""
    row = session.execute(
        select(
            CareCircle.name,
            CareCircle.account_id,
            CareCircle.first_name,
            Account.display_name,
            Account.first_name.label("account_first_name"),
        )
        .outerjoin(Account, Account.id == CareCircle.account_id)
        .where(CareCircle.id == circle_id)
    ).one_or_none()
    if row is None:
        return ""
    return name_for(
        viewer,
        own_name=row.name,
        patient_account_id=row.account_id,
        patient_account_name=row.display_name or row.account_first_name,
        patient_first_name=row.first_name,
    )
