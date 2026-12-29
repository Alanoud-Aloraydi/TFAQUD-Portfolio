from datetime import date, datetime, time
from uuid import UUID

from sqlalchemy import (
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Index,
    Text,
    Time,
    UniqueConstraint,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import db


MISSED = ("dose_missed", "measurement_missed", "appointment_missed")

REMINDERS = (
    "dose_reminder",
    "measurement_reminder",
    "appointment_day_before",
    "appointment_soon",
    "appointment_today",
)

KINDS = MISSED + REMINDERS


class NotificationLog(db.Model):
    """One row per notification: sent or still being tried"""

    __tablename__ = "notification_log"
    __table_args__ = (
        CheckConstraint(
            "kind IN (" + ", ".join(f"'{kind}'" for kind in KINDS) + ")",
            name="kind",
        ),
        CheckConstraint(
            "(kind IN ('dose_missed', 'appointment_missed')) "
            "= (time_of_day IS NULL)",
            name="time_of_day",
        ),
        CheckConstraint("tries >= 1", name="tries"),
        Index(
            "uq_notification_log_kind_target_id_scheduled_on_time_of_day",
            "kind", "target_id", "scheduled_on", "time_of_day",
            unique=True,
            postgresql_nulls_not_distinct=True,
        ),
    )

    id: Mapped[UUID] = mapped_column(
        primary_key=True, server_default=text("gen_random_uuid()")
    )
    kind: Mapped[str] = mapped_column(Text)
    target_id: Mapped[UUID]
    scheduled_on: Mapped[date] = mapped_column(Date)
    time_of_day: Mapped[time | None] = mapped_column(Time)
    sent_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=text("now()"), index=True
    )
    retry_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), comment="Null once the push was sent."
    )
    tries: Mapped[int] = mapped_column(server_default=text("1"))


class TaskSnooze(db.Model):

    __tablename__ = "task_snooze"
    __table_args__ = (
        CheckConstraint("task IN ('dose', 'measurement')", name="task_kind"),
        CheckConstraint("minutes BETWEEN 1 AND 720", name="minutes_range"),
        CheckConstraint("tries >= 0", name="tries"),
        UniqueConstraint(
            "task", "task_id", "scheduled_on", "time_of_day",
            name="uq_task_snooze_task",
        ),
        Index(
            "ix_task_snooze_waiting", "remind_at",
            postgresql_where=text("notified_at IS NULL"),
        ),
    )

    id: Mapped[UUID] = mapped_column(
        primary_key=True, server_default=text("gen_random_uuid()")
    )
    care_circle_id: Mapped[UUID] = mapped_column(
        ForeignKey("care_circle.id", ondelete="CASCADE"), index=True
    )
    task: Mapped[str] = mapped_column(Text)
    task_id: Mapped[UUID]
    scheduled_on: Mapped[date] = mapped_column(Date)
    time_of_day: Mapped[time] = mapped_column(Time)
    minutes: Mapped[int]
    remind_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    snoozed_by_account_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("account.id", ondelete="SET NULL"), index=True
    )
    notified_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )
    retry_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )
    tries: Mapped[int] = mapped_column(server_default=text("0"))


class PushOutbox(db.Model):
    """One row per push that still has to reach one account"""

    __tablename__ = "push_outbox"
    __table_args__ = (
        CheckConstraint("tries >= 0", name="tries"),
    )

    id: Mapped[UUID] = mapped_column(
        primary_key=True, server_default=text("gen_random_uuid()")
    )
    account_id: Mapped[UUID] = mapped_column(
        ForeignKey("account.id", ondelete="CASCADE"), index=True
    )
    message: Mapped[dict] = mapped_column(JSONB)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    retry_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), index=True
    )
    tries: Mapped[int] = mapped_column(server_default=text("0"))
