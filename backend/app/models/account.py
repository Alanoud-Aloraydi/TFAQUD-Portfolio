from datetime import date, datetime
from uuid import UUID

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Index,
    Text,
    false,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import db


class Account(db.Model):
    """The ``account`` table: one row per person known by a verified email"""

    __tablename__ = "account"
    __table_args__ = (
        CheckConstraint(
            "phone_number ~ '^\\+[1-9][0-9]{1,14}$'",
            name="phone_format",
        ),
        CheckConstraint(
            "email = lower(email) AND email LIKE '%_@_%'", name="email"
        ),
        CheckConstraint(
            "username ~ '^[a-z][a-z0-9_.]{2,19}$'", name="username"
        ),
        CheckConstraint(
            "(policy_version IS NULL) = (policy_accepted_at IS NULL)",
            name="policy_acceptance",
        ),
        CheckConstraint(
            "app_mode IN ('detailed', 'simplified')",
            name="app_mode",
        ),
        CheckConstraint(
            "(first_name IS NULL AND last_name IS NULL "
            "AND display_name IS NULL) OR "
            "(first_name IS NOT NULL AND last_name IS NOT NULL "
            "AND display_name IS NOT NULL "
            "AND length(btrim(first_name)) BETWEEN 1 AND 50 "
            "AND length(btrim(last_name)) BETWEEN 1 AND 50 "
            "AND length(btrim(display_name)) BETWEEN 1 AND 30)",
            name="profile_names",
        ),
        CheckConstraint(
            "birth_date IS NULL OR birth_date >= DATE '1900-01-01'",
            name="birth_date",
        ),
        CheckConstraint(
            "city IS NULL OR length(btrim(city)) BETWEEN 1 AND 60",
            name="city",
        ),
        CheckConstraint(
            "avatar_code IS NULL OR avatar_code IN "
            "('w1_1', 'w1_3', 'w6_1', 'w6_3', 'w7_1', 'w7_3', "
            "'m1_1', 'm1_3', 'm2_1', 'm2_3', 'm6_1', 'm6_3', "
            "'sh_1', 'sh_3', 'gh_3')",
            name="avatar_code",
        ),
    )

    id: Mapped[UUID] = mapped_column(
        primary_key=True,
        server_default=text("gen_random_uuid()"),
    )
    email: Mapped[str | None] = mapped_column(
        Text,
        unique=True,
        comment="Null only for an account from before emails.",
    )
    username: Mapped[str | None] = mapped_column(
        Text, unique=True, comment="Null until onboarding saves the profile."
    )
    phone_number: Mapped[str | None] = mapped_column(
        Text, comment="For calls from the circle; nobody verified it."
    )
    first_name: Mapped[str | None] = mapped_column(
        Text,
        comment="Null until onboarding saves the profile.",
    )
    last_name: Mapped[str | None] = mapped_column(Text)
    display_name: Mapped[str | None] = mapped_column(Text)
    avatar_code: Mapped[str | None] = mapped_column(Text)
    app_mode: Mapped[str | None] = mapped_column(
        Text,
        comment="Null until the account first joins care.",
    )
    birth_date: Mapped[date | None] = mapped_column(
        comment=(
            "Null for an account made before onboarding asked; required once "
            "the account is a patient."
        ),
    )
    city: Mapped[str | None] = mapped_column(Text)
    policy_version: Mapped[str | None] = mapped_column(
        Text, comment="The privacy policy the person agreed to last."
    )
    policy_accepted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=text("now()"),
    )


class AccountIdentity(db.Model):
    """The ``account_identity`` table: a Google or Apple sign-in"""

    __tablename__ = "account_identity"
    __table_args__ = (
        CheckConstraint("provider IN ('google', 'apple')", name="provider"),
    )

    provider: Mapped[str] = mapped_column(Text, primary_key=True)
    subject: Mapped[str] = mapped_column(Text, primary_key=True)
    account_id: Mapped[UUID] = mapped_column(
        ForeignKey("account.id", ondelete="CASCADE"), index=True
    )
    refresh_token: Mapped[str | None] = mapped_column(
        Text, comment="Apple's; ends that sign-in when the account goes."
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=text("now()")
    )


class AccountSession(db.Model):
    """One independently revocable sign-in; only refresh hashes are stored"""

    __tablename__ = "account_session"
    __table_args__ = (
        CheckConstraint("revoked_at >= created_at", name="revocation_order"),
        Index(
            "ix_account_session_revoked_at", "revoked_at",
            postgresql_where=text("revoked_at IS NOT NULL"),
        ),
        CheckConstraint(
            "refresh_token_hash ~ '^[0-9a-f]{64}$'", name="refresh_hash"
        ),
        CheckConstraint(
            "previous_refresh_hash ~ '^[0-9a-f]{64}$'",
            name="previous_refresh_hash",
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True)
    account_id: Mapped[UUID] = mapped_column(
        ForeignKey("account.id", ondelete="CASCADE"), index=True
    )
    refresh_token_hash: Mapped[str] = mapped_column(Text, unique=True)
    previous_refresh_hash: Mapped[str | None] = mapped_column(
        Text, unique=True, comment="Works until the current token is used."
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )
    push_subscription_id: Mapped[UUID | None] = mapped_column(unique=True)
    server_reminders: Mapped[bool] = mapped_column(
        default=False, server_default=false()
    )


class OtpRequest(db.Model):
    """The ``otp_request`` table: one request for a sign-in code by email"""

    __tablename__ = "otp_request"
    __table_args__ = (
        CheckConstraint(
            "code_hash ~ '^[0-9a-f]{64}$'", name="code_hash"
        ),
        CheckConstraint("wrong_try_count >= 0", name="wrong_try_count"),
        CheckConstraint(
            "status IN ('pending', 'verified', 'superseded')", name="status"
        ),
        CheckConstraint(
            "(status = 'verified') = (verified_at IS NOT NULL)",
            name="verification_state",
        ),
        CheckConstraint(
            "verified_at >= created_at", name="verification_order"
        ),
        CheckConstraint("expires_at > created_at", name="expiry_order"),
        Index(
            "uq_otp_request_email_pending",
            "email",
            unique=True,
            postgresql_where=text("status = 'pending'"),
        ),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(Text, index=True)
    code_hash: Mapped[str | None] = mapped_column(
        Text, comment="Of the last code sent; null until one is."
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), index=True
    )
    expires_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        comment="Null until the first code is sent.",
    )
    wrong_try_count: Mapped[int] = mapped_column(server_default=text("0"))
    status: Mapped[str] = mapped_column(Text, server_default="pending")
    verified_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )


class OtpSend(db.Model):

    __tablename__ = "otp_send"
    __table_args__ = (
        CheckConstraint(
            "status IN ('reserved', 'sent', 'failed')", name="status"
        ),
        CheckConstraint(
            "(status = 'sent') = (sent_at IS NOT NULL)", name="delivery_state"
        ),
        CheckConstraint("sent_at >= created_at", name="delivery_order"),
        Index(
            "ix_otp_send_otp_request_id_created_at",
            "otp_request_id", "created_at",
        ),
        Index("ix_otp_send_device_id_created_at", "device_id", "created_at"),
        Index("ix_otp_send_client_ip_created_at", "client_ip", "created_at"),
    )

    id: Mapped[UUID] = mapped_column(primary_key=True)
    otp_request_id: Mapped[UUID] = mapped_column(
        ForeignKey("otp_request.id", ondelete="CASCADE")
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    status: Mapped[str] = mapped_column(Text, server_default="reserved")
    sent_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    device_id: Mapped[str | None] = mapped_column(Text)
    client_ip: Mapped[str | None] = mapped_column(Text)
