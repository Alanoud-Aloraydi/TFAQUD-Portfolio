import uuid
from datetime import datetime, timedelta

from app.auth.sessions import SessionRecord, SessionStore
from app.auth.tokens import (
    AccessClaims,
    IssuedSession,
    decode_access_token,
    encode_access_token,
    hash_refresh_token,
    new_refresh_token,
    next_refresh_token,
)
from app.core.errors import Unauthorized


class SessionService:

    def __init__(
        self,
        store: SessionStore,
        secret_key: str,
        access_ttl: timedelta,
        clock,
    ):
        self._store = store
        self._secret = secret_key
        self._access_ttl = access_ttl
        self._clock = clock

    def create_session(self, user_id: str) -> IssuedSession:
        now = self._clock.now()
        session_id = uuid.uuid4().hex
        refresh_token = new_refresh_token()

        self._store.add(
            SessionRecord(
                id=session_id,
                user_id=user_id,
                refresh_token_hash=hash_refresh_token(refresh_token),
                created_at=now,
            )
        )
        return self._issue(user_id, session_id, refresh_token, now)

    def sign_out(self, session_id: str) -> None:
        """End the session; its tokens stop working"""
        self._store.revoke(session_id, self._clock.now())

    def authenticate(self, access_token: str) -> AccessClaims:
        """Return who is calling or raise Unauthorized"""
        claims = decode_access_token(
            self._secret, access_token, self._clock.now()
        )
        record = self._store.get(claims.session_id)
        if (
            record is None
            or record.is_revoked
            or record.user_id != claims.user_id
        ):
            raise Unauthorized(
                "The session has ended. Sign in again.", code="session_revoked"
            )
        return claims

    def refresh(self, refresh_token: str) -> IssuedSession:
        """New tokens; the one used works until the new one is used"""
        now = self._clock.now()
        used = hash_refresh_token(refresh_token)
        following = next_refresh_token(self._secret, refresh_token)
        record = self._store.get_by_refresh_hash(used)
        if (
            record is None
            or record.is_revoked
            or not self._store.rotate(
                record.id, used, hash_refresh_token(following)
            )
        ):
            raise Unauthorized(
                "The refresh token is not valid. Sign in again.",
                code="invalid_refresh_token",
            )
        return self._issue(record.user_id, record.id, following, now)

    def _issue(
        self, user_id: str, session_id: str, refresh_token: str, now: datetime
    ) -> IssuedSession:
        expires_at = now + self._access_ttl
        return IssuedSession(
            access_token=encode_access_token(
                self._secret, user_id, session_id, now, expires_at
            ),
            access_token_expires_at=expires_at,
            refresh_token=refresh_token,
            session_id=session_id,
        )
