from flask import Blueprint

from app.auth.decorators import current_account_id, require_auth
from app.care.authz import READERS, require_circle_role
from app.core.database import transaction
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.files.service import tidy_soon
from app.files.support import file_answer
from app.photos.inputs import AvatarRequest
from app.photos.queries import member_portrait
from app.photos.service import PhotoService
from app.photos.support import uploaded_photo


bp = Blueprint("photos", __name__, url_prefix="/api/v1")


@bp.get("/accounts/me/photo")
@require_auth
def my_photo():
    """Read the authenticated account's private image"""
    with transaction() as session:
        photos = PhotoService(session)
        file_id = photos.file_id("account", current_account_id())
        return file_answer(session, file_id)


@bp.put("/accounts/me/photo")
@require_auth
def save_my_photo():
    """Save a cropped profile photo and clear any avatar selection"""
    data = uploaded_photo()
    with transaction() as session:
        PhotoService(session).show_photo("account", current_account_id(), data)
    tidy_soon()
    return answer({"saved": True})


@bp.put("/accounts/me/avatar")
@require_auth
def save_my_avatar():
    """Choose an avatar in place of the account photo"""
    code = parse_json_body(AvatarRequest).avatar_code
    with transaction() as session:
        PhotoService(session).show_avatar(
            "account", current_account_id(), code
        )
    tidy_soon()
    return answer({"avatar_code": code})


@bp.delete("/accounts/me/avatar")
@require_auth
def clear_my_avatar():
    """Restore the account's initial-letter appearance"""
    with transaction() as session:
        PhotoService(session).show_avatar(
            "account", current_account_id(), None
        )
    tidy_soon()
    return answer({"avatar_code": None})


@bp.get("/circles/<circle_id>/members/<account_id>/photo")
@require_circle_role(*READERS)
def member_photo(circle_id, account_id):
    """Read only a current member's account photo"""
    with transaction() as session:
        portrait = member_portrait(
            session, parse_uuid(circle_id), parse_uuid(account_id)
        )
        file_id = PhotoService(session).file_id(*portrait)
        return file_answer(session, file_id)
