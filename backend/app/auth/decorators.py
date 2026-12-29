from functools import wraps
from uuid import UUID

from flask import g, request

from app.auth.tokens import AccessClaims
from app.core.errors import Unauthorized
from app.core.extensions import get_session_service
from app.core.protection import limit_account
from app.core.validation import parse_uuid


def authenticate_request() -> AccessClaims:
    """Read the `Authorization: Bearer <token>` header and check it"""
    header = request.headers.get("Authorization", "")
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token.strip():
        raise Unauthorized(
            "Send the access token as 'Authorization: Bearer <token>'.",
            code="missing_token",
        )
    claims = get_session_service().authenticate(token.strip())
    limit_account(claims.user_id)
    g.auth = claims
    return claims


def current_auth() -> AccessClaims:
    """The account and session of the signed-in request"""
    return g.auth


def current_account_id() -> UUID:
    """The id of the signed-in account"""
    return parse_uuid(g.auth.user_id)


def require_auth(view):
    """Allow the endpoint only with a valid access token of a live session"""
    @wraps(view)
    def wrapper(*args, **kwargs):
        """Check the sign-in then run the endpoint"""
        authenticate_request()
        return view(*args, **kwargs)

    return wrapper
