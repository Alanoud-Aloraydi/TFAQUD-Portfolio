from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Index,
    LargeBinary,
    String,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import db


class StoredFile(db.Model):
    """A private photo or voice note whose bytes never change"""

    __tablename__ = "stored_file"
    __table_args__ = (
        CheckConstraint(
            "content_type IN ('image/jpeg', 'image/png', 'audio/mp4')",
            name="content_type",
        ),
        CheckConstraint("size BETWEEN 1 AND 5242880", name="size"),
        CheckConstraint(
            "data IS NULL OR octet_length(data) = size", name="data_size"
        ),
        Index(
            "ix_stored_file_waiting",
            "created_at",
            postgresql_where=text("data IS NOT NULL"),
        ),
    )

    id: Mapped[UUID] = mapped_column(
        primary_key=True, server_default=text("gen_random_uuid()")
    )
    content_type: Mapped[str] = mapped_column(String(20))
    size: Mapped[int]
    data: Mapped[bytes | None] = mapped_column(
        LargeBinary, deferred=True, comment="Null once the bucket has it."
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=text("now()")
    )
