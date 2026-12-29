from uuid import UUID

from sqlalchemy import ForeignKey
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import db


class AccountPhoto(db.Model):
    """An account's own photo; a patient with an account shares it"""

    __tablename__ = "account_photo"

    account_id: Mapped[UUID] = mapped_column(
        ForeignKey("account.id", ondelete="CASCADE"), primary_key=True
    )
    file_id: Mapped[UUID] = mapped_column(
        ForeignKey("stored_file.id"), unique=True
    )


class CareCirclePhoto(db.Model):
    """The photo of a patient without an account"""

    __tablename__ = "care_circle_photo"

    care_circle_id: Mapped[UUID] = mapped_column(
        ForeignKey("care_circle.id", ondelete="CASCADE"), primary_key=True
    )
    file_id: Mapped[UUID] = mapped_column(
        ForeignKey("stored_file.id"), unique=True
    )


class MedicationPlanPhoto(db.Model):
    """A medicine's photo shared by its versions"""

    __tablename__ = "medication_plan_photo"

    medication_plan_id: Mapped[UUID] = mapped_column(
        ForeignKey("medication_plan.id", ondelete="CASCADE"), primary_key=True
    )
    file_id: Mapped[UUID] = mapped_column(
        ForeignKey("stored_file.id"), unique=True
    )
