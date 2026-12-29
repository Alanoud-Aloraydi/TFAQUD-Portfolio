from datetime import datetime
from uuid import UUID

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Index, Text, text
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import db


REQUEST_TABLE_ARGS = (
    CheckConstraint(
        "proposed_app_mode IN ('detailed', 'simplified')",
        name="proposed_app_mode",
    ),
    CheckConstraint(
        "status IN ('pending', 'accepted', 'completed', 'declined', "
        "'cancelled', 'superseded')",
        name="status",
    ),
    CheckConstraint(
        "(status = 'completed' AND care_circle_id IS NOT NULL "
        "AND completed_at IS NOT NULL) OR "
        "(status <> 'completed' AND care_circle_id IS NULL "
        "AND completed_at IS NULL)",
        name="completion",
    ),
    CheckConstraint(
        "(status <> 'accepted' OR responded_by_account_id IS NOT NULL) "
        "AND (status NOT IN ('accepted', 'completed', 'declined') "
        "OR responded_at IS NOT NULL)",
        name="consent",
    ),
    Index(
        "uq_care_circle_request_requested_by_addressee_open",
        "requested_by_account_id",
        "addressee",
        unique=True,
        postgresql_where=text("status IN ('pending', 'accepted')"),
    ),
    Index(
        "uq_care_circle_request_responded_by_account_id_accepted",
        "responded_by_account_id",
        unique=True,
        postgresql_where=text("status = 'accepted'"),
    ),
    Index("ix_care_circle_request_addressee", "addressee"),
)


class CareCircleRequest(db.Model):
    """The ``care_circle_request`` table (API: /circle-requests)"""

    __tablename__ = "care_circle_request"
    __table_args__ = REQUEST_TABLE_ARGS

    id: Mapped[UUID] = mapped_column(
        primary_key=True,
        server_default=text("gen_random_uuid()"),
    )
    requested_by_account_id: Mapped[UUID] = mapped_column(
        ForeignKey("account.id", ondelete="CASCADE"),
        index=True,
    )
    addressee: Mapped[str] = mapped_column(
        Text, comment="The email or username the requester wrote."
    )
    addressee_account_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("account.id", ondelete="SET NULL"),
        index=True,
        comment="Null while the email has no account.",
    )
    proposed_app_mode: Mapped[str] = mapped_column(Text)
    status: Mapped[str] = mapped_column(Text, server_default="pending")
    care_circle_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("care_circle.id", ondelete="CASCADE"),
        unique=True,
    )
    responded_by_account_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("account.id", ondelete="SET NULL"),
        index=True,
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=text("now()"),
    )
    responded_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
    )
    completed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
    )


class CareCircleInvitation(db.Model):

    __tablename__ = "care_circle_invitation"
    __table_args__ = (
        CheckConstraint(
            "status IN ('pending', 'accepted', 'declined', 'cancelled')",
            name="status",
        ),
        Index(
            "uq_care_circle_invitation_care_circle_id_addressee_pending",
            "care_circle_id",
            "addressee",
            unique=True,
            postgresql_where=text("status = 'pending'"),
        ),
        CheckConstraint(
            "status NOT IN ('accepted', 'declined') "
            "OR responded_at IS NOT NULL",
            name="responded_state",
        ),
        Index("ix_care_circle_invitation_addressee", "addressee"),
    )

    id: Mapped[UUID] = mapped_column(
        primary_key=True,
        server_default=text("gen_random_uuid()"),
    )
    care_circle_id: Mapped[UUID] = mapped_column(
        ForeignKey("care_circle.id", ondelete="CASCADE"),
        index=True,
    )
    invited_by_account_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("account.id", ondelete="SET NULL"),
        index=True,
    )
    addressee: Mapped[str] = mapped_column(
        Text, comment="The email or username the manager wrote."
    )
    addressee_account_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("account.id", ondelete="SET NULL"),
        index=True,
        comment="Null while the email has no account.",
    )
    status: Mapped[str] = mapped_column(Text, server_default="pending")
    responded_by_account_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("account.id", ondelete="SET NULL"),
        index=True,
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=text("now()"),
    )
    last_sent_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=text("now()"),
    )
    responded_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
    )
