from flask import request

from app.core.errors import ValidationFailed
from app.core.protection import uploaded_bytes
from app.photos.formats import MAX_PHOTO_BYTES


def uploaded_photo() -> bytes:
    if request.mimetype not in ("image/jpeg", "image/png"):
        raise ValidationFailed(code="invalid_photo")
    return uploaded_bytes(MAX_PHOTO_BYTES)
