"""Keep the refresh token before the current one.

Each refresh replaces the token. The one before works until the new one is
used, so an answer lost on the way signs nobody out. Going back leaves only
the current tokens: a phone that still has the one before signs in again.

Revision ID: 0076
Revises: 0075
"""

import sqlalchemy as sa
from alembic import op

revision = "0076"
down_revision = "0075"
branch_labels = None
depends_on = None

TABLE = "account_session"
COLUMN = "previous_refresh_hash"


def upgrade():
    op.add_column(TABLE, sa.Column(
        COLUMN, sa.Text(), comment="Works until the current token is used."))
    op.create_check_constraint(
        op.f(f"ck_{TABLE}_{COLUMN}"), TABLE,
        f"{COLUMN} ~ '^[0-9a-f]{{64}}$'")
    op.create_unique_constraint(
        op.f(f"uq_{TABLE}_{COLUMN}"), TABLE, [COLUMN])


def downgrade():
    op.drop_column(TABLE, COLUMN)
