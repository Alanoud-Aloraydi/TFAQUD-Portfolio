from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.database import has_database, transaction
from app.core.errors import NotFound
from app.models import Account, CareCircle


def accounts_by_id(session: Session, ids: set[UUID]) -> dict[UUID, Account]:
    """Return accounts keyed by id in one query for every id in `ids`"""
    if not ids:
        return {}
    rows = session.scalars(select(Account).where(Account.id.in_(ids)))
    return {row.id: row for row in rows}


def recorder_response(account: Account | None) -> dict | None:
    if account is None:
        return None
    return {
        "account_id": str(account.id),
        "name": account.display_name,
        "avatar_code": account.avatar_code,
    }


def find_account(session: Session, account_id: UUID) -> Account:
    """Read the account or answer not found"""
    account = session.get(Account, account_id)
    if account is None:
        raise NotFound("This user does not exist.", code="user_not_found")
    return account


def avatar_code_of(account_id: UUID) -> str | None:
    """Return the account's avatar or none without a database"""
    if not has_database():
        return None
    with transaction() as session:
        account = session.get(Account, account_id)
        return account.avatar_code if account else None


def patient_circle_id(account_id: UUID) -> str | None:
    """Return the one circle the account is the patient of"""
    if not has_database():
        return None
    with transaction() as session:
        circle_id = session.scalar(
            select(CareCircle.id).where(CareCircle.account_id == account_id)
        )
    return None if circle_id is None else str(circle_id)
