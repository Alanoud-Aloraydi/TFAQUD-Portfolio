from flask import Blueprint

from app.auth.decorators import current_auth, require_auth
from app.care.deletion import AccountDeletion
from app.care.work import care_work
from app.core.background import run_later
from app.core.extensions import (
    get_apple_tokens,
    get_clock,
    get_user_store,
)
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_optional_json_body
from app.users.inputs import (
    DeleteAccountInput,
    PolicyRequest,
    ProfileRequest,
)
from app.users.service import ProfileService


bp = Blueprint("users", __name__, url_prefix="/api/v1/accounts")


def _profiles() -> ProfileService:
    return ProfileService(get_user_store(), get_clock().now())


@bp.get("/me")
@require_auth
def read_account():
    """The signed-in account as the account page needs it"""
    return answer({"account": _profiles().account(current_auth().user_id)})


@bp.delete("/me")
@require_auth
def delete_account():
    """Delete the account and end every sign-in of it"""
    body = parse_optional_json_body(DeleteAccountInput)
    apple = get_apple_tokens()
    tokens = apple and get_user_store().identity_tokens(current_auth().user_id)
    with care_work() as work:
        AccountDeletion(work.session).delete_account(
            work.actor,
            patient_choice=body.patient_choice,
            delete_last_managed_circles=body.delete_last_managed_circles,
        )
    for token in tokens or ():
        run_later(apple.revoke, token)
    return "", 204


@bp.post("/me/policy")
@require_auth
def accept_policy():
    """Record that the person agreed to the terms and the privacy policy"""
    body = parse_json_body(PolicyRequest)
    account = _profiles().accept_policy(current_auth().user_id, body.version)
    return answer({"account": account})


@bp.put("/me/profile")
@require_auth
def save_profile():
    body = parse_json_body(ProfileRequest)
    account = _profiles().save(current_auth().user_id, body)
    return answer({"account": account})
