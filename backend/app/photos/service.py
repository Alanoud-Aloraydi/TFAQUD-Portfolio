from uuid import UUID

from sqlalchemy.orm import Session

from app.core.errors import NotFound
from app.files.service import keep_file
from app.models import (
    Account,
    AccountPhoto,
    CareCircle,
    CareCirclePhoto,
    MedicationPlan,
    MedicationPlanPhoto,
)
from app.photos.formats import photo_type


_OWNERS = {
    "account": (Account, AccountPhoto),
    "patient": (CareCircle, CareCirclePhoto),
    "medication": (MedicationPlan, MedicationPlanPhoto),
}


class PhotoService:
    """Store one image per owner with serialized replacements"""

    def __init__(self, session: Session):
        self.session = session

    def file_id(self, kind: str, owner_id: UUID) -> UUID:
        """The file of the owner's image or not found"""
        photo = self._photo(kind, owner_id)
        if photo is None:
            raise NotFound()
        return photo.file_id

    def show_photo(self, kind: str, owner_id: UUID, data: bytes) -> None:
        """Show this photo of a person instead of any character"""
        self.put(kind, owner_id, data)
        self._owner(kind, owner_id).avatar_code = None

    def show_avatar(
        self, kind: str, owner_id: UUID, code: str | None
    ) -> None:
        """Show a character or the first letter instead of the photo"""
        self.delete(kind, owner_id)
        self._owner(kind, owner_id).avatar_code = code

    def put(self, kind: str, owner_id: UUID, data: bytes) -> None:
        """Replace the image after locking the owner row"""
        content_type = photo_type(data)
        self._owner(kind, owner_id, lock=True)
        file_id = keep_file(self.session, data, content_type)
        photo = self._photo(kind, owner_id)
        if photo is None:
            _, table = _OWNERS[kind]
            key = table.__table__.primary_key.columns.keys()[0]
            photo = table(**{key: owner_id}, file_id=file_id)
            self.session.add(photo)
        else:
            photo.file_id = file_id
        self.session.flush()

    def delete(self, kind: str, owner_id: UUID) -> None:
        """Remove an image but retain its owner"""
        self._owner(kind, owner_id, lock=True)
        photo = self._photo(kind, owner_id)
        if photo is not None:
            self.session.delete(photo)
            self.session.flush()

    def _photo(self, kind: str, owner_id: UUID):
        _, table = _OWNERS[kind]
        return self.session.get(table, owner_id)

    def _owner(self, kind: str, owner_id: UUID, *, lock: bool = False):
        model, _ = _OWNERS[kind]
        owner = self.session.get(model, owner_id, with_for_update=lock)
        if owner is None:
            raise NotFound()
        return owner
