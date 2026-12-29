from uuid import UUID

from sqlalchemy import select, update
from sqlalchemy.dialects.postgresql import insert

from app.core.database import db, transaction
from app.core.errors import ServiceUnavailable
from app.legal.policy import POLICY_VERSION
from app.models import Account, AccountIdentity, CareCircle
from app.users.store import User, UserStore, email_taken, username_taken


def as_user(account: Account) -> User:
    """Keep API fields and compact IDs outside persistence"""
    return User(
        id=account.id.hex,
        email=account.email,
        username=account.username,
        phone_number=account.phone_number,
        created_at=account.created_at,
        first_name=account.first_name,
        last_name=account.last_name,
        display_name=account.display_name,
        app_mode=account.app_mode,
        birth_date=account.birth_date,
        city=account.city,
        accepted_policy=account.policy_version,
    )


def account_key(user_id: str) -> UUID | None:
    try:
        return UUID(user_id)
    except (ValueError, TypeError, AttributeError):
        return None


_CREATION_ATTEMPTS = 3


class PostgresUserStore(UserStore):
    """Own one short transaction per existing account-store operation"""

    def get_or_create_by_email(self, email, now):
        """Use database uniqueness including concurrent first sign-ins"""
        with transaction():
            for _ in range(_CREATION_ATTEMPTS):
                account = db.session.scalar(
                    insert(Account)
                    .values(email=email, created_at=now)
                    .on_conflict_do_nothing(index_elements=["email"])
                    .returning(Account)
                )
                if account is not None:
                    return as_user(account), True
                account = db.session.scalar(
                    select(Account)
                    .where(Account.email == email)
                    .with_for_update()
                )
                if account is not None:
                    return as_user(account), False
            raise ServiceUnavailable(
                "The account changed. Try signing in again."
            )

    def get(self, user_id):
        """Read a detached API value without leaking ORM state"""
        key = account_key(user_id)
        return self._one(Account.id == key) if key else None

    def find_by_username(self, username):
        return self._one(Account.username == username)

    def find_by_identity(self, provider, subject):
        return self._one(Account.id == (
            select(AccountIdentity.account_id)
            .where(
                AccountIdentity.provider == provider,
                AccountIdentity.subject == subject,
            )
            .scalar_subquery()
        ))

    @staticmethod
    def _one(condition) -> User | None:
        with transaction():
            account = db.session.scalar(select(Account).where(condition))
            return as_user(account) if account else None

    def link_identity(self, user_id, provider, subject, refresh_token):
        with transaction():
            db.session.execute(
                insert(AccountIdentity)
                .values(
                    provider=provider,
                    subject=subject,
                    account_id=UUID(user_id),
                    refresh_token=refresh_token,
                )
                .on_conflict_do_nothing()
            )

    def identity_tokens(self, user_id):
        with transaction():
            return list(db.session.scalars(
                select(AccountIdentity.refresh_token).where(
                    AccountIdentity.account_id == UUID(user_id),
                    AccountIdentity.refresh_token.is_not(None),
                )
            ))

    def set_email(self, user_id, email):
        with transaction():
            account = self._locked(user_id)
            if account is None or account.email or self._has(email=email):
                raise email_taken()
            account.email = email
            db.session.flush()
            return as_user(account)

    def accept_policy(self, user_id, now):
        with transaction():
            account = self._locked(user_id)
            if account is None:
                return None
            if account.policy_version != POLICY_VERSION:
                account.policy_version = POLICY_VERSION
                account.policy_accepted_at = now
            db.session.flush()
            return as_user(account)

    def update_profile(self, user_id, *, time_zone=None, **changes):
        with transaction():
            account = self._locked(user_id)
            if account is None:
                return None
            username = changes.get("username", account.username)
            if username != account.username and self._has(username=username):
                raise username_taken()
            for field, value in changes.items():
                setattr(account, field, value)
            if time_zone is not None:
                db.session.execute(
                    update(CareCircle)
                    .where(CareCircle.account_id == account.id)
                    .values(time_zone=time_zone)
                )
            db.session.flush()
            return as_user(account)

    @staticmethod
    def _locked(user_id: str) -> Account | None:
        key = account_key(user_id)
        return key and db.session.get(Account, key, with_for_update=True)

    @staticmethod
    def _has(**wanted) -> bool:
        return db.session.scalar(
            select(Account.id).filter_by(**wanted)
        ) is not None
