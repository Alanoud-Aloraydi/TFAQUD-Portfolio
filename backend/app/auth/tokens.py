import base64
import hashlib
import hmac
import secrets
from dataclasses import dataclass
from datetime import datetime

import jwt

from app.core.errors import Unauthorized


@dataclass(frozen=True)
class IssuedSession:
    """The tokens of a session and when the access token ends"""

    access_token: str
    access_token_expires_at: datetime
    refresh_token: str
    session_id: str


def new_refresh_token() -> str:
    """A new random refresh token long enough that it cannot be guessed"""
    return secrets.token_urlsafe(32)


def next_refresh_token(secret: str, refresh_token: str) -> str:
    """The one token after this so a repeated refresh gets the same answer"""
    digest = hmac.new(
        secret.encode(), b"refresh:" + refresh_token.encode(), hashlib.sha256
    ).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode()


def hash_refresh_token(refresh_token: str) -> str:
    return hashlib.sha256(refresh_token.encode("utf-8")).hexdigest()


_ALGORITHM = "HS256"

_ACCESS_TYPE = "access"


@dataclass(frozen=True)
class AccessClaims:
    """What a valid access token says: the account and the session"""

    user_id: str
    session_id: str


def encode_access_token(
    secret: str,
    user_id: str,
    session_id: str,
    issued_at: datetime,
    expires_at: datetime,
) -> str:
    payload = {
        "typ": _ACCESS_TYPE,
        "sub": user_id,
        "sid": session_id,
        "iat": int(issued_at.timestamp()),
        "exp": int(expires_at.timestamp()),
    }
    return jwt.encode(payload, secret, algorithm=_ALGORITHM)


def decode_access_token(
    secret: str, token: str, now: datetime
) -> AccessClaims:
    """Check the signature and the expiry"""
    try:
        payload = jwt.decode(
            token,
            secret,
            algorithms=[_ALGORITHM],
            options={
                "verify_exp": False,
                "verify_iat": False,
                "verify_nbf": False,
                "require": ["typ", "sub", "sid", "exp"],
            },
        )
    except jwt.PyJWTError as exc:
        raise Unauthorized(
            "The access token is not valid.", code="invalid_token"
        ) from exc

    if payload.get("typ") != _ACCESS_TYPE:
        raise Unauthorized(
            "The access token is not valid.", code="invalid_token"
        )
    if now.timestamp() >= payload["exp"]:
        raise Unauthorized(
            "The access token has expired.", code="access_token_expired"
        )

    return AccessClaims(user_id=payload["sub"], session_id=payload["sid"])
