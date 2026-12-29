import threading
from abc import ABC, abstractmethod
from dataclasses import dataclass, replace
from datetime import datetime
from uuid import UUID

from sqlalchemy import func, or_, select, update

from app.core.database import transaction
from app.models import AccountSession


@dataclass(frozen=True)
class SessionRecord:

    id: str
    user_id: str
    refresh_token_hash: str
    created_at: datetime
    revoked_at: datetime | None = None
    previous_refresh_hash: str | None = None

    @property
    def is_revoked(self) -> bool:
        """Whether this sign-in was ended"""
        return self.revoked_at is not None


class SessionStore(ABC):
    """Where sign-in sessions are kept"""

    @abstractmethod
    def add(self, record: SessionRecord) -> None: ...

    @abstractmethod
    def get(self, session_id: str) -> SessionRecord | None: ...

    @abstractmethod
    def get_by_refresh_hash(
        self, refresh_token_hash: str
    ) -> SessionRecord | None:
        """The session whose refresh token or the one before has this hash"""

    @abstractmethod
    def rotate(self, session_id: str, used: str, following: str) -> bool:
        """Replace the used token unless a later one was used meanwhile"""

    @abstractmethod
    def revoke(self, session_id: str, at: datetime) -> bool:
        """Mark the session revoked"""


def _accepts(record: SessionRecord, refresh_hash: str) -> bool:
    return refresh_hash in (
        record.refresh_token_hash, record.previous_refresh_hash
    )


class InMemorySessionStore(SessionStore):

    def __init__(self):
        self._lock = threading.Lock()
        self._by_id: dict[str, SessionRecord] = {}

    def add(self, record: SessionRecord) -> None:
        """Keep the session under its id"""
        with self._lock:
            self._by_id[record.id] = record

    def get(self, session_id: str) -> SessionRecord | None:
        """The session with this id or None"""
        with self._lock:
            return self._by_id.get(session_id)

    def get_by_refresh_hash(
        self, refresh_token_hash: str
    ) -> SessionRecord | None:
        with self._lock:
            return next(
                (
                    record
                    for record in self._by_id.values()
                    if _accepts(record, refresh_token_hash)
                ),
                None,
            )

    def rotate(self, session_id: str, used: str, following: str) -> bool:
        with self._lock:
            record = self._by_id.get(session_id)
            if record is None or not _accepts(record, used):
                return False
            self._by_id[session_id] = replace(
                record,
                refresh_token_hash=following,
                previous_refresh_hash=used,
            )
            return True

    def revoke(self, session_id: str, at: datetime) -> bool:
        with self._lock:
            record = self._by_id.get(session_id)
            if record is None:
                return False
            if not record.is_revoked:
                self._by_id[session_id] = replace(record, revoked_at=at)
            return True


def _record(row):
    if row is None:
        return None
    return SessionRecord(
        id=row.id.hex,
        user_id=row.account_id.hex,
        refresh_token_hash=row.refresh_token_hash,
        created_at=row.created_at,
        revoked_at=row.revoked_at,
        previous_refresh_hash=row.previous_refresh_hash,
    )


def _has_token(refresh_hash: str):
    return or_(
        AccountSession.refresh_token_hash == refresh_hash,
        AccountSession.previous_refresh_hash == refresh_hash,
    )


class PostgresSessionStore(SessionStore):
    """Persist independent sessions and preserve the first revocation time"""

    def add(self, record):
        """Keep a new session row"""
        with transaction() as session:
            session.add(
                AccountSession(
                    id=UUID(record.id),
                    account_id=UUID(record.user_id),
                    refresh_token_hash=record.refresh_token_hash,
                    created_at=record.created_at,
                    revoked_at=record.revoked_at,
                )
            )
            session.flush()

    def get(self, session_id):
        try:
            key = UUID(session_id)
        except (ValueError, TypeError, AttributeError):
            return None
        with transaction() as session:
            return _record(session.get(AccountSession, key))

    def get_by_refresh_hash(self, refresh_token_hash):
        with transaction() as session:
            return _record(
                session.scalar(
                    select(AccountSession).where(
                        _has_token(refresh_token_hash)
                    )
                )
            )

    def rotate(self, session_id, used, following):
        with transaction() as session:
            return (
                session.execute(
                    update(AccountSession)
                    .where(
                        AccountSession.id == UUID(session_id),
                        _has_token(used),
                    )
                    .values(
                        refresh_token_hash=following,
                        previous_refresh_hash=used,
                    )
                ).rowcount
                > 0
            )

    def revoke(self, session_id, at):
        try:
            key = UUID(session_id)
        except (ValueError, TypeError, AttributeError):
            return False
        with transaction() as session:
            return (
                session.execute(
                    update(AccountSession)
                    .where(AccountSession.id == key)
                    .values(
                        revoked_at=func.coalesce(AccountSession.revoked_at, at)
                    )
                ).rowcount
                > 0
            )
