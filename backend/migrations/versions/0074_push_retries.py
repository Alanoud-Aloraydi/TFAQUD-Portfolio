"""Keep a push until it is sent.

- `push_outbox` holds the pushes about a change, saved with the change.
- `notification_log` and `task_snooze` say when to try an unsent one again.

The rows already there count as sent. Going back drops the unsent pushes.

Revision ID: 0074
Revises: 0073
"""

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects.postgresql import JSONB

revision = "0074"
down_revision = "0073"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column("notification_log", sa.Column(
        "retry_at", sa.DateTime(timezone=True),
        comment="Null once the push was sent."))
    op.add_column("notification_log", sa.Column(
        "tries", sa.Integer(), nullable=False, server_default=sa.text("1")))
    op.create_check_constraint(
        op.f("ck_notification_log_tries"), "notification_log", "tries >= 1")
    op.add_column("task_snooze", sa.Column(
        "retry_at", sa.DateTime(timezone=True)))
    op.add_column("task_snooze", sa.Column(
        "tries", sa.Integer(), nullable=False, server_default=sa.text("0")))
    op.create_check_constraint(
        op.f("ck_task_snooze_tries"), "task_snooze", "tries >= 0")
    op.create_table(
        "push_outbox",
        sa.Column("id", sa.Uuid(), nullable=False,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("account_id", sa.Uuid(), nullable=False),
        sa.Column("message", JSONB(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("retry_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("tries", sa.Integer(), nullable=False,
                  server_default=sa.text("0")),
        sa.CheckConstraint("tries >= 0", name=op.f("ck_push_outbox_tries")),
        sa.ForeignKeyConstraint(
            ["account_id"], ["account.id"], ondelete="CASCADE",
            name=op.f("fk_push_outbox_account_id_account")),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_push_outbox")),
    )
    op.create_index(
        op.f("ix_push_outbox_account_id"), "push_outbox", ["account_id"])
    op.create_index(
        op.f("ix_push_outbox_retry_at"), "push_outbox", ["retry_at"])


def downgrade():
    op.drop_table("push_outbox")
    for table in ("task_snooze", "notification_log"):
        op.drop_constraint(op.f(f"ck_{table}_tries"), table, type_="check")
        op.drop_column(table, "tries")
        op.drop_column(table, "retry_at")
