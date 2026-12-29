from uuid import UUID

from sqlalchemy.orm import Session

from app.core.errors import NotFound
from app.models import CareCircle


def find_circle(
    session: Session, circle_id: UUID, *, lock: bool = False
) -> CareCircle:
    """Read the circle with its patient or answer not found"""
    circle = session.get(
        CareCircle, circle_id, with_for_update=lock, populate_existing=lock
    )
    if circle is None:
        raise NotFound("The care circle does not exist.")
    return circle
