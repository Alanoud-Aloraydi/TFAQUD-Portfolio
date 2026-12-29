"""Keep photos and voice notes in one table, out of their owners' rows.

`stored_file` holds each file until the bucket has it: then its `data` is
null. A photo or a visit names its file. Going back needs every file to be
in the database again.

Revision ID: 0075
Revises: 0074
"""

import sqlalchemy as sa
from alembic import op

revision = "0075"
down_revision = "0074"
branch_labels = None
depends_on = None

PHOTOS = ("account_photo", "care_circle_photo", "medication_plan_photo")
PHOTO_SIZE = "octet_length(data) BETWEEN 1 AND 4194304"
AUDIO_SIZE = "audio IS NULL OR octet_length(audio) <= 5242880"


def upgrade():
    op.create_table(
        "stored_file",
        sa.Column("id", sa.Uuid(), nullable=False,
                  server_default=sa.text("gen_random_uuid()")),
        sa.Column("content_type", sa.String(20), nullable=False),
        sa.Column("size", sa.Integer(), nullable=False),
        sa.Column("data", sa.LargeBinary(),
                  comment="Null once the bucket has it."),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False,
                  server_default=sa.text("now()")),
        sa.CheckConstraint(
            "content_type IN ('image/jpeg', 'image/png', 'audio/mp4')",
            name=op.f("ck_stored_file_content_type")),
        sa.CheckConstraint("size BETWEEN 1 AND 5242880",
                           name=op.f("ck_stored_file_size")),
        sa.CheckConstraint("data IS NULL OR octet_length(data) = size",
                           name=op.f("ck_stored_file_data_size")),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_stored_file")),
    )
    op.create_index("ix_stored_file_waiting", "stored_file", ["created_at"],
                    postgresql_where=sa.text("data IS NOT NULL"))
    for table in PHOTOS:
        _to_files(table, "data", "file_id", "image/png")
        op.alter_column(table, "file_id", nullable=False)
    _to_files("appointment_visit", "audio", "audio_file_id", "audio/mp4")


def _to_files(table, bytes_column, file_column, content_type):
    """Move the bytes of a column to files that the rows name"""
    op.add_column(table, sa.Column(file_column, sa.Uuid()))
    op.execute(
        f"UPDATE {table} SET {file_column} = gen_random_uuid() "
        f"WHERE octet_length({bytes_column}) > 0"
    )
    op.execute(
        "INSERT INTO stored_file (id, content_type, size, data) "
        f"SELECT {file_column}, '{content_type}', "
        f"octet_length({bytes_column}), {bytes_column} "
        f"FROM {table} WHERE {file_column} IS NOT NULL"
    )
    op.drop_column(table, bytes_column)
    op.create_foreign_key(
        op.f(f"fk_{table}_{file_column}_stored_file"),
        table, "stored_file", [file_column], ["id"])
    op.create_unique_constraint(
        op.f(f"uq_{table}_{file_column}"), table, [file_column])


def downgrade():
    if op.get_bind().scalar(sa.text(
        "SELECT EXISTS (SELECT 1 FROM stored_file WHERE data IS NULL)"
    )):
        raise RuntimeError("Some files are only in the bucket.")
    for table in PHOTOS:
        _from_files(table, "data", "file_id")
        op.alter_column(table, "data", nullable=False)
        op.create_check_constraint(
            op.f(f"ck_{table}_data_size"), table, PHOTO_SIZE)
    _from_files("appointment_visit", "audio", "audio_file_id")
    op.create_check_constraint(
        op.f("ck_appointment_visit_audio_size"), "appointment_visit",
        AUDIO_SIZE)
    op.drop_table("stored_file")


def _from_files(table, bytes_column, file_column):
    """Give the rows their bytes back"""
    op.add_column(table, sa.Column(bytes_column, sa.LargeBinary()))
    op.execute(
        f"UPDATE {table} SET {bytes_column} = stored_file.data "
        f"FROM stored_file WHERE stored_file.id = {table}.{file_column}"
    )
    op.drop_column(table, file_column)
