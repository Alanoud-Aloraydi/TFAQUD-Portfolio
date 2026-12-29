from flask import Blueprint

from app.auth.decorators import current_account_id
from app.care.authz import (
    CircleRole,
    READERS,
    RECORDERS,
    current_circle_role,
    require_circle_role,
)
from app.core.database import transaction
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.files.service import tidy_soon
from app.files.support import file_answer
from app.photos.inputs import AvatarRequest
from app.photos.queries import (
    medicine_image,
    patient_portrait,
    writable_portrait,
)
from app.photos.service import PhotoService
from app.photos.support import uploaded_photo

bp = Blueprint(
    "circle_photos", __name__, url_prefix="/api/v1/circles/<circle_id>"
)


@bp.get("/patient/photo")
@require_circle_role(*READERS)
def patient_photo(circle_id):
    """Read the selected circle's patient portrait"""
    with transaction() as session:
        portrait = patient_portrait(session, parse_uuid(circle_id))
        file_id = PhotoService(session).file_id(*portrait)
        return file_answer(session, file_id)


@bp.put("/patient/photo")
@require_circle_role(*RECORDERS)
def save_patient_photo(circle_id):
    data = uploaded_photo()
    with transaction() as session:
        PhotoService(session).show_photo(*_writable(session, circle_id), data)
    tidy_soon()
    return answer({"saved": True})


@bp.put("/patient/avatar")
@require_circle_role(*RECORDERS)
def save_patient_avatar(circle_id):
    """Choose a character for the patient"""
    code = parse_json_body(AvatarRequest).avatar_code
    with transaction() as session:
        PhotoService(session).show_avatar(*_writable(session, circle_id), code)
    tidy_soon()
    return answer({"avatar_code": code})


@bp.delete("/patient/avatar")
@require_circle_role(*RECORDERS)
def clear_patient_avatar(circle_id):
    """Restore the patient's initial-letter appearance"""
    with transaction() as session:
        PhotoService(session).show_avatar(*_writable(session, circle_id), None)
    tidy_soon()
    return answer({"avatar_code": None})


def _writable(session, circle_id: str):
    return writable_portrait(
        session,
        parse_uuid(circle_id),
        current_account_id(),
        current_circle_role(),
    )


@bp.get("/medication-plans/<plan_id>/photo")
@require_circle_role(*READERS)
def medication_photo(circle_id, plan_id):
    """Read a medication photo only inside its care circle"""
    with transaction() as session:
        image = medicine_image(
            session, parse_uuid(circle_id), parse_uuid(plan_id)
        )
        file_id = PhotoService(session).file_id(*image)
        return file_answer(session, file_id)


@bp.put("/medication-plans/<plan_id>/photo")
@require_circle_role(CircleRole.MANAGER, area="medications")
def save_medication_photo(circle_id, plan_id):
    """Save a plan-level photo shared by its versions"""
    data = uploaded_photo()
    with transaction() as session:
        image = medicine_image(
            session, parse_uuid(circle_id), parse_uuid(plan_id)
        )
        PhotoService(session).put(*image, data)
    tidy_soon()
    return answer({"saved": True})


@bp.delete("/medication-plans/<plan_id>/photo")
@require_circle_role(CircleRole.MANAGER, area="medications")
def remove_medication_photo(circle_id, plan_id):
    """Remove the photo without changing medication history"""
    with transaction() as session:
        image = medicine_image(
            session, parse_uuid(circle_id), parse_uuid(plan_id)
        )
        PhotoService(session).delete(*image)
    tidy_soon()
    return answer({"saved": True})
