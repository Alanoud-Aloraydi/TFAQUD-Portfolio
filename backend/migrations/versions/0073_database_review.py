"""Close the gaps a database review found.

- `appointment.reminder_lead_minutes` is checked 5 to 360, as the API is.
- A measurement plan has one open version at most.
- `measurement_reading.plan_version_id` keeps only the composite key.
- Readings get the circle plus time indexes the lists use.
- Requests and invitations record when they were answered.
- Indexes for the foreign keys and the purge scans that had none.
- The duplicate appointment circle index goes.

Rows that break a new check are repaired first. Going back removes the
checks and indexes and makes the old ones again; repaired rows stay.

Revision ID: 0073
Revises: 0072
"""

from alembic import op

revision = "0073"
down_revision = "0072"
branch_labels = None
depends_on = None

OLD_CONSENT = (
    "status <> 'accepted' OR "
    "(responded_by_account_id IS NOT NULL AND responded_at IS NOT NULL)"
)
NEW_CONSENT = (
    "(status <> 'accepted' OR responded_by_account_id IS NOT NULL) "
    "AND (status NOT IN ('accepted', 'completed', 'declined') "
    "OR responded_at IS NOT NULL)"
)
RESPONDED = (
    "status NOT IN ('accepted', 'declined') OR responded_at IS NOT NULL"
)
VERSION_OPEN = "uq_measurement_plan_version_measurement_plan_id_open"
READING = "measurement_reading"
SINGLE_FK = "fk_measurement_reading_plan_version_id_measurement_plan_version"

REPAIRS = (
    "UPDATE appointment SET reminder_lead_minutes = "
    "LEAST(360, GREATEST(5, reminder_lead_minutes)) "
    "WHERE reminder_lead_minutes NOT BETWEEN 5 AND 360",
    "UPDATE measurement_plan_version v SET effective_until_on = ("
    "SELECT min(n.effective_from_on) FROM measurement_plan_version n "
    "WHERE n.measurement_plan_id = v.measurement_plan_id "
    "AND n.effective_from_on > v.effective_from_on) "
    "WHERE v.effective_until_on IS NULL AND EXISTS ("
    "SELECT 1 FROM measurement_plan_version n "
    "WHERE n.measurement_plan_id = v.measurement_plan_id "
    "AND n.effective_from_on > v.effective_from_on)",
    "UPDATE care_circle_request SET responded_at = "
    "COALESCE(completed_at, created_at) "
    "WHERE status IN ('accepted', 'completed', 'declined') "
    "AND responded_at IS NULL",
    "UPDATE care_circle_invitation SET responded_at = last_sent_at "
    "WHERE status IN ('accepted', 'declined') AND responded_at IS NULL",
)

INDEXES = (
    ("ix_care_circle_leader_account_id", "care_circle",
     ["leader_account_id"], None),
    ("ix_task_snooze_snoozed_by_account_id", "task_snooze",
     ["snoozed_by_account_id"], None),
    ("ix_otp_request_created_at", "otp_request", ["created_at"], None),
    ("ix_account_session_revoked_at", "account_session", ["revoked_at"],
     "revoked_at IS NOT NULL"),
    ("ix_measurement_reading_care_circle_id_measured_at", READING,
     ["care_circle_id", "measured_at"], None),
    ("ix_measurement_reading_care_circle_id_scheduled_on", READING,
     ["care_circle_id", "scheduled_on"], "plan_version_id IS NOT NULL"),
)


def upgrade():
    for statement in REPAIRS:
        op.execute(statement)
    op.create_check_constraint(
        op.f("ck_appointment_reminder_lead_minutes"), "appointment",
        "reminder_lead_minutes BETWEEN 5 AND 360")
    op.create_index(VERSION_OPEN, "measurement_plan_version",
                    ["measurement_plan_id"], unique=True,
                    postgresql_where="effective_until_on IS NULL")
    op.drop_constraint(SINGLE_FK, READING, type_="foreignkey")
    for name, table, columns, where in INDEXES:
        op.create_index(name, table, columns, postgresql_where=where)
    op.drop_index("ix_measurement_reading_care_circle_id", READING)
    op.drop_index("ix_appointment_care_circle_id", "appointment")
    op.drop_constraint(op.f("ck_care_circle_request_consent"),
                       "care_circle_request", type_="check")
    op.create_check_constraint(op.f("ck_care_circle_request_consent"),
                               "care_circle_request", NEW_CONSENT)
    op.create_check_constraint(
        op.f("ck_care_circle_invitation_responded_state"),
        "care_circle_invitation", RESPONDED)


def downgrade():
    op.drop_constraint(op.f("ck_care_circle_invitation_responded_state"),
                       "care_circle_invitation", type_="check")
    op.drop_constraint(op.f("ck_care_circle_request_consent"),
                       "care_circle_request", type_="check")
    op.create_check_constraint(op.f("ck_care_circle_request_consent"),
                               "care_circle_request", OLD_CONSENT)
    op.create_index("ix_appointment_care_circle_id", "appointment",
                    ["care_circle_id"])
    op.create_index("ix_measurement_reading_care_circle_id", READING,
                    ["care_circle_id"])
    for name, table, _columns, _where in reversed(INDEXES):
        op.drop_index(name, table)
    op.create_foreign_key(SINGLE_FK, READING, "measurement_plan_version",
                          ["plan_version_id"], ["id"], ondelete="CASCADE")
    op.drop_index(VERSION_OPEN, "measurement_plan_version")
    op.drop_constraint(op.f("ck_appointment_reminder_lead_minutes"),
                       "appointment", type_="check")
