from uuid import UUID

from flask import Response, redirect, request

from app.core.errors import NotFound, ServiceUnavailable
from app.core.extensions import get_bucket
from app.models import StoredFile


def file_answer(session, file_id: UUID) -> Response:
    """A private file itself or a short link to it in the bucket"""
    response = _answer(session, file_id)
    # The phone may keep it but asks each time whether it still may see it
    response.headers["Cache-Control"] = "private, no-cache"
    response.set_etag(file_id.hex)
    return response


def _answer(session, file_id: UUID) -> Response:
    if request.if_none_match.contains_weak(file_id.hex):
        return Response(status=304)
    file = session.get(StoredFile, file_id)
    if file is None:
        raise NotFound()
    if file.data is not None:
        return Response(bytes(file.data), mimetype=file.content_type)
    bucket = get_bucket()
    if bucket is None:
        raise ServiceUnavailable()
    return redirect(bucket.link(file_id))
