import logging
from uuid import UUID

from sqlalchemy import delete, exists, select, update
from sqlalchemy.orm import Session

from app.core.background import run_later
from app.core.database import transaction
from app.core.extensions import get_bucket
from app.models import (
    AccountPhoto,
    AppointmentVisit,
    CareCirclePhoto,
    MedicationPlanPhoto,
    StoredFile,
)

log = logging.getLogger(__name__)

BATCH = 50

_NAMED_BY = (
    AccountPhoto.file_id,
    CareCirclePhoto.file_id,
    MedicationPlanPhoto.file_id,
    AppointmentVisit.audio_file_id,
)


def keep_file(session: Session, data: bytes, content_type: str) -> UUID:
    """Save a new file with the change that names it"""
    file = StoredFile(content_type=content_type, size=len(data), data=data)
    session.add(file)
    session.flush()
    return file.id


def tidy_soon() -> None:
    """After the commit of a change that saved or dropped a file"""
    if get_bucket() is not None:
        run_later(tidy_files)


def tidy_files() -> None:
    """What the database still holds goes to the bucket and the unused go"""
    _move_to_bucket()
    _remove_unused()


def _move_to_bucket() -> None:
    bucket = get_bucket()
    if bucket is None:
        return
    with transaction() as session:
        waiting = list(session.scalars(
            select(StoredFile.id)
            .where(StoredFile.data.is_not(None))
            .order_by(StoredFile.created_at)
            .limit(BATCH)
        ))
    for file_id in waiting:
        with transaction() as session:
            row = session.execute(
                select(StoredFile.data, StoredFile.content_type)
                .where(StoredFile.id == file_id, StoredFile.data.is_not(None))
            ).one_or_none()
        if row is None:
            continue
        if not bucket.put(file_id, bytes(row.data), row.content_type):
            return
        with transaction() as session:
            moved = session.execute(
                update(StoredFile)
                .where(StoredFile.id == file_id)
                .values(data=None)
            ).rowcount
        # Dropped by its owner while it was on the way
        if not moved:
            bucket.delete(file_id)


def _remove_unused() -> None:
    """The photos and voice notes that were replaced or whose owner is gone"""
    with transaction() as session:
        unused = session.execute(
            select(StoredFile.id, StoredFile.data.is_(None).label("moved"))
            .where(*(~exists().where(name == StoredFile.id)
                     for name in _NAMED_BY))
            .limit(BATCH)
        ).all()
    for file_id, moved in unused:
        if moved and not _gone_from_bucket(file_id):
            return
        with transaction() as session:
            session.execute(delete(StoredFile).where(
                StoredFile.id == file_id,
                StoredFile.data.is_(None) == moved,
            ))


def _gone_from_bucket(file_id: UUID) -> bool:
    bucket = get_bucket()
    if bucket is None:
        log.warning("Files wait in a bucket that has no settings.")
        return False
    return bucket.delete(file_id)
