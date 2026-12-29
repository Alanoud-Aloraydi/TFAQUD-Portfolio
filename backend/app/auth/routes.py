import re

from flask import Blueprint, jsonify, request

from app.auth.decorators import current_auth, require_auth
from app.auth.inputs import (
    IdentityRequest,
    RefreshRequest,
    RequestCodeRequest,
    VerifyCodeRequest,
)
from app.core.errors import Unauthorized
from app.core.extensions import (
    get_session_service,
    get_sign_in_service,
    get_user_store,
)
from app.core.protection import client_ip, limit_network
from app.core.validation import parse_json_body


_DEVICE_ID = re.compile(r"^[A-Za-z0-9-]{8,64}$")


def device_id() -> str | None:
    """The app's install id (X-Device-Id) when it looks like one"""
    value = request.headers.get("X-Device-Id", "").strip()
    return value if _DEVICE_ID.match(value) else None


bp = Blueprint("auth", __name__, url_prefix="/api/v1/auth")

bp.before_request(limit_network)


@bp.post("/request-code")
def request_code():
    body = parse_json_body(RequestCodeRequest)
    sent = get_sign_in_service().send_code(
        body.login,
        body.verification_id,
        device_id=device_id(),
        client_ip=client_ip(),
    )
    return jsonify(
        verification_id=sent.request_id,
        resend_after_seconds=sent.resend_after_seconds,
    )


@bp.post("/verify-code")
def verify_code():
    body = parse_json_body(VerifyCodeRequest)
    return _signed_in(
        get_sign_in_service().verify_code(body.verification_id, body.code)
    )


@bp.post("/identity")
def sign_in_with_identity():
    """Sign in with the ID token of Google or Apple"""
    body = parse_json_body(IdentityRequest)
    return _signed_in(
        get_sign_in_service().sign_in_with(
            body.provider, body.id_token, body.authorization_code
        )
    )


def _signed_in(result):
    session = result.session
    return jsonify(
        access_token=session.access_token,
        access_token_expires_at=session.access_token_expires_at.isoformat(),
        refresh_token=session.refresh_token,
        account=result.user.to_dict(),
    )


@bp.post("/confirm-email")
@require_auth
def confirm_email():
    """Give an account from before emails the email its code was sent to"""
    body = parse_json_body(VerifyCodeRequest)
    user = get_sign_in_service().confirm_email(
        current_auth().user_id, body.verification_id, body.code
    )
    return jsonify(account=user.to_dict())


@bp.post("/refresh")
def refresh():
    """New tokens for a live refresh token"""
    body = parse_json_body(RefreshRequest)
    issued = get_session_service().refresh(body.refresh_token)
    return jsonify(
        access_token=issued.access_token,
        access_token_expires_at=issued.access_token_expires_at.isoformat(),
        refresh_token=issued.refresh_token,
    )


@bp.post("/sign-out")
@require_auth
def sign_out():
    """End this sign-in session"""
    get_session_service().sign_out(current_auth().session_id)
    return "", 204


@bp.get("/session")
@require_auth
def session_info():
    auth = current_auth()
    user = get_user_store().get(auth.user_id)
    if user is None:
        raise Unauthorized(code="session_revoked")
    return jsonify(
        account_id=auth.user_id,
        session_id=auth.session_id,
        account=user.to_dict(),
    )
