"""Know people by a verified email and a username, not by a phone number.

- `account` gets the email, the username and the agreed privacy policy. The
  phone number is optional and may repeat: nobody verifies it any more.
- `account_identity` keeps the Google and Apple sign-ins of an account.
- `otp_request` names an email and keeps the hash of its code. Its rows live
  for minutes, so the old ones go.
- Invitations and circle requests name whom they are for as it was written,
  and that person's account. Open ones to a number with no account are
  cancelled: nobody can sign in with a number any more.

Accounts from before keep their sessions; the app asks them for an email.
The demo accounts get theirs here.
Going back needs every account to have a phone number again.

Revision ID: 0077
Revises: 0076
"""

import sqlalchemy as sa
from alembic import op

revision = "0077"
down_revision = "0076"
branch_labels = None
depends_on = None

PHONE = "phone_number ~ '^\\+[1-9][0-9]{1,14}$'"
OPEN_REQUEST = "status IN ('pending', 'accepted')"
PENDING = "status = 'pending'"

ACCOUNT_COLUMNS = (
    ("email", sa.Text(), "Null only for an account from before emails."),
    ("username", sa.Text(), "Null until onboarding saves the profile."),
    ("policy_version", sa.Text(),
     "The privacy policy the person agreed to last."),
    ("policy_accepted_at", sa.DateTime(timezone=True), None),
)
ACCOUNT_CHECKS = (
    ("email", "email = lower(email) AND email LIKE '%_@_%'"),
    ("username", "username ~ '^[a-z][a-z0-9_.]{2,19}$'"),
    ("policy_acceptance",
     "(policy_version IS NULL) = (policy_accepted_at IS NULL)"),
)

# The test server's demo accounts, whose numbers were made up
DEMO_PEOPLE = (
    ("lina", "+966500000001"),
    ("sara", "+966500000002"),
    ("khaled", "+966500000004"),
)

# table, old column, who wrote it, the unique index before and after
ADDRESSED = (
    ("care_circle_request", "patient_phone_number", "requester",
     "requested_by_account_id", OPEN_REQUEST,
     "uq_care_circle_request_requested_by_patient_phone_number_open",
     "uq_care_circle_request_requested_by_addressee_open"),
    ("care_circle_invitation", "invitee_phone_number", "manager",
     "care_circle_id", PENDING,
     "uq_care_circle_invitation_circle_invitee_phone_number_pending",
     "uq_care_circle_invitation_care_circle_id_addressee_pending"),
)


def upgrade():
    for name, kind, comment in ACCOUNT_COLUMNS:
        op.add_column("account", sa.Column(name, kind, comment=comment))
    for name, condition in ACCOUNT_CHECKS:
        op.create_check_constraint(
            op.f(f"ck_account_{name}"), "account", condition)
    for name in ("email", "username"):
        op.create_unique_constraint(
            op.f(f"uq_account_{name}"), "account", [name])
    op.drop_constraint(
        op.f("uq_account_phone_number"), "account", type_="unique")
    op.alter_column("account", "phone_number", nullable=True,
                    comment="For calls from the circle; nobody verified it.")
    for name, phone in DEMO_PEOPLE:
        op.execute(
            f"UPDATE account SET email = '{name}@example.com', "
            f"username = 'demo_{name}' WHERE phone_number = '{phone}'")
    _create_identities()
    _name_codes_by("phone_number", "email")
    op.add_column("otp_request", sa.Column(
        "code_hash", sa.Text(),
        comment="Of the last code sent; null until one is."))
    op.create_check_constraint(
        op.f("ck_otp_request_code_hash"), "otp_request",
        "code_hash ~ '^[0-9a-f]{64}$'")
    for change in ADDRESSED:
        _address_people(*change)


def _create_identities():
    op.create_table(
        "account_identity",
        sa.Column("provider", sa.Text(), nullable=False),
        sa.Column("subject", sa.Text(), nullable=False),
        sa.Column("account_id", sa.Uuid(), nullable=False),
        sa.Column(
            "refresh_token", sa.Text(),
            comment="Apple's; ends that sign-in when the account goes."),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False,
                  server_default=sa.text("now()")),
        sa.CheckConstraint(
            "provider IN ('google', 'apple')",
            name=op.f("ck_account_identity_provider")),
        sa.ForeignKeyConstraint(
            ["account_id"], ["account.id"], ondelete="CASCADE",
            name=op.f("fk_account_identity_account_id_account")),
        sa.PrimaryKeyConstraint(
            "provider", "subject", name=op.f("pk_account_identity")),
    )
    op.create_index(op.f("ix_account_identity_account_id"),
                    "account_identity", ["account_id"])


def _name_codes_by(old, new):
    table = "otp_request"
    op.execute(f"DELETE FROM {table}")
    if old == "phone_number":
        op.drop_constraint(
            op.f("ck_otp_request_phone_format"), table, type_="check")
    op.drop_index(f"uq_otp_request_{old}_pending", table)
    op.drop_index(op.f(f"ix_otp_request_{old}"), table)
    op.alter_column(table, old, new_column_name=new)
    op.create_index(op.f(f"ix_otp_request_{new}"), table, [new])
    op.create_index(f"uq_otp_request_{new}_pending", table, [new],
                    unique=True, postgresql_where=PENDING)
    if new == "phone_number":
        op.create_check_constraint(
            op.f("ck_otp_request_phone_format"), table, PHONE)


def _address_people(table, column, writer, owner, is_open, before, after):
    op.drop_constraint(op.f(f"ck_{table}_phone_format"), table, type_="check")
    op.drop_index(before, table)
    op.drop_index(f"ix_{table}_{column}", table)
    op.alter_column(table, column, new_column_name="addressee",
                    comment=f"The email or username the {writer} wrote.")
    op.add_column(table, sa.Column(
        "addressee_account_id", sa.Uuid(),
        comment="Null while the email has no account."))
    op.create_foreign_key(
        op.f(f"fk_{table}_addressee_account_id_account"), table, "account",
        ["addressee_account_id"], ["id"], ondelete="SET NULL")
    op.execute(
        f"UPDATE {table} SET addressee_account_id = account.id "
        f"FROM account WHERE account.phone_number = {table}.addressee")
    op.execute(
        f"UPDATE {table} SET status = 'cancelled' "
        f"WHERE addressee_account_id IS NULL AND {is_open}")
    op.create_index(op.f(f"ix_{table}_addressee_account_id"), table,
                    ["addressee_account_id"])
    op.create_index(f"ix_{table}_addressee", table, ["addressee"])
    op.create_index(after, table, [owner, "addressee"], unique=True,
                    postgresql_where=is_open)


def downgrade():
    for change in reversed(ADDRESSED):
        _address_numbers(*change)
    op.drop_column("otp_request", "code_hash")
    _name_codes_by("email", "phone_number")
    op.drop_table("account_identity")
    op.alter_column("account", "phone_number", nullable=False, comment=None)
    op.create_unique_constraint(
        op.f("uq_account_phone_number"), "account", ["phone_number"])
    for name, _kind, _comment in reversed(ACCOUNT_COLUMNS):
        op.drop_column("account", name)


def _address_numbers(table, column, _writer, owner, is_open, before, after):
    op.drop_index(after, table)
    op.drop_index(f"ix_{table}_addressee", table)
    op.execute(
        f"UPDATE {table} SET addressee = account.phone_number "
        f"FROM account WHERE account.id = {table}.addressee_account_id")
    op.execute(f"DELETE FROM {table} WHERE addressee NOT LIKE '+%'")
    op.drop_column(table, "addressee_account_id")
    op.alter_column(table, "addressee", new_column_name=column, comment=None)
    op.create_index(f"ix_{table}_{column}", table, [column])
    op.create_index(before, table, [owner, column], unique=True,
                    postgresql_where=is_open)
    op.create_check_constraint(
        op.f(f"ck_{table}_phone_format"), table,
        PHONE.replace("phone_number", column))
