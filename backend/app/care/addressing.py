from uuid import UUID

from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.core.errors import NotFound
from app.models import Account


def find_person(session: Session, written: str) -> Account | None:
    """The account of an email or a username; an email may have none yet"""
    if "@" in written:
        return session.scalar(select(Account).where(Account.email == written))
    account = session.scalar(
        select(Account).where(Account.username == written)
    )
    if account is None:
        raise NotFound(
            "No account has this username.", code="username_not_found"
        )
    return account


def addressed_to(row_type, account: Account):
    """The rows of this table that are for the account"""
    return or_(
        row_type.addressee_account_id == account.id,
        row_type.addressee == account.email,
    )


def is_for(row, account: Account) -> bool:
    return (
        row.addressee_account_id == account.id
        or row.addressee == account.email
    )


def addressee_id(session: Session, row) -> UUID | None:
    """The account the row is for or None when its email has none yet"""
    return row.addressee_account_id or session.scalar(
        select(Account.id).where(Account.email == row.addressee)
    )
