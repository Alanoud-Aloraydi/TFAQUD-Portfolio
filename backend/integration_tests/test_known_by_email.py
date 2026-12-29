"""People are found by an email or a username, on PostgreSQL."""

from pathlib import Path
from types import SimpleNamespace
from uuid import UUID

import pytest
from flask_migrate import downgrade, upgrade
from sqlalchemy import select, text
from sqlalchemy.orm import Session

from app.core.database import db
from app.core.errors import Conflict
from app.models import Account, AccountIdentity, CareCircleInvitation
from app.users.postgres import PostgresUserStore
from integration_tests.helpers import Api, error_code, offline_circle

DIRECTORY = str(Path(__file__).resolve().parents[1] / "migrations")


@pytest.fixture
def store(database, database_app):
    with database_app.app_context():
        yield PostgresUserStore()
        db.session.remove()


def invite(api, circle, addressee):
    return api.post(
        f"/api/v1/circles/{circle.id}/invitations", {"addressee": addressee}
    )


def test_an_invitation_by_username_reaches_its_account(
    database_app, database, account
):
    owner, guest = account(), account()
    circle = offline_circle(database, owner)

    sent = invite(Api(database_app, owner), circle, f"@{guest.username} ")

    assert sent.status_code == 201, sent.json
    assert sent.json["invitation"]["addressee"] == guest.username
    [received] = Api(database_app, guest).get(
        "/api/v1/invitations"
    ).json["invitations"]
    assert received["id"] == sent.json["invitation"]["id"]


def test_an_invitation_stays_with_the_person_who_changes_their_username(
    database_app, database, account
):
    owner, guest, other = account(), account(), account()
    circle = offline_circle(database, owner)
    username = guest.username
    invite(Api(database_app, owner), circle, username)

    with Session(database) as session, session.begin():
        session.get(Account, guest.id).username = "new_name"
        session.flush()
        session.get(Account, other.id).username = username

    def waiting(person):
        api = Api(database_app, person)
        return len(api.get("/api/v1/invitations").json["invitations"])

    assert (waiting(guest), waiting(other)) == (1, 0)


def test_the_email_and_the_username_of_one_person_make_one_invitation(
    database_app, database, account
):
    owner, guest = account(), account()
    circle = offline_circle(database, owner)
    api = Api(database_app, owner)

    first = invite(api, circle, guest.email).json["invitation"]
    second = invite(api, circle, guest.username).json["invitation"]

    assert first["id"] == second["id"]


@pytest.mark.parametrize("url", ["circles/{}/invitations", "circle-requests"])
def test_a_username_nobody_has_is_said(database_app, database, account, url):
    owner = account()
    circle = offline_circle(database, owner)
    body = {"addressee": "nobody"}
    if url == "circle-requests":
        body["proposed_app_mode"] = "simplified"

    answer = Api(database_app, owner).post(
        "/api/v1/" + url.format(circle.id), body
    )

    assert error_code(answer, 404) == "username_not_found"


def test_an_account_from_before_emails_gets_one(store, account):
    old = account()
    with Session(db.engine) as session, session.begin():
        session.get(Account, old.id).email = None
    taken = account()

    with pytest.raises(Conflict) as refused:
        store.set_email(old.id.hex, taken.email)
    assert refused.value.code == "email_taken"

    assert store.set_email(old.id.hex, "a@example.com").email == (
        "a@example.com"
    )


def test_two_accounts_cannot_have_one_username(store, account):
    first, second = account(), account()

    with pytest.raises(Conflict) as refused:
        store.update_profile(second.id.hex, username=first.username)

    assert refused.value.code == "username_taken"


def test_an_agreement_keeps_its_version_and_its_time(
    database_app, database, account
):
    person = account()
    api = Api(database_app, person)
    version = api.get("/api/v1/accounts/me").json["account"]["policy_version"]

    api.post("/api/v1/accounts/me/policy", {"version": version})

    with Session(database) as session:
        kept = session.get(Account, person.id)
        assert kept.policy_version == version
        assert kept.policy_accepted_at is not None


def test_deleting_an_account_ends_its_apple_sign_in(
    database_app, database, account, store, monkeypatch
):
    person, ended = account(), []
    store.link_identity(person.id.hex, "apple", "person-1", "its-token")
    monkeypatch.setitem(
        database_app.extensions,
        "apple_tokens",
        SimpleNamespace(revoke=ended.append),
    )

    gone = Api(database_app, person).delete("/api/v1/accounts/me")

    assert gone.status_code == 204
    assert ended == ["its-token"]
    with Session(database) as session:
        assert session.scalar(select(AccountIdentity.subject)) is None


OLD_ROWS = """
INSERT INTO account
  (id, phone_number, first_name, last_name, display_name, birth_date, city,
   app_mode)
VALUES
  ('00000000-0000-4000-8000-000000000001', '+966500000001',
   'Lina', 'Family', 'Lina', '1990-01-01', 'Riyadh', 'detailed'),
  ('00000000-0000-4000-8000-000000000002', '+966500000077',
   'Sami', 'Family', 'Sami', '1990-01-01', 'Riyadh', 'detailed');
INSERT INTO care_circle
  (id, name, first_name, last_name, birth_date, city, time_zone) VALUES
  ('00000000-0000-4000-8000-000000000003', 'c', 'Nora', 'Family',
   '1950-01-01', 'Riyadh', 'Asia/Riyadh');
INSERT INTO care_circle_manager (account_id, care_circle_id) VALUES
  ('00000000-0000-4000-8000-000000000001',
   '00000000-0000-4000-8000-000000000003');
INSERT INTO care_circle_invitation
  (care_circle_id, invited_by_account_id, invitee_phone_number, last_sent_at)
VALUES
  ('00000000-0000-4000-8000-000000000003',
   '00000000-0000-4000-8000-000000000001', '+966500000077', now()),
  ('00000000-0000-4000-8000-000000000003',
   '00000000-0000-4000-8000-000000000001', '+966500000088', now());
"""


def test_the_people_known_by_a_number_are_kept(database):
    downgrade(directory=DIRECTORY, revision="0076")
    try:
        with database.begin() as connection:
            connection.execute(text(OLD_ROWS))
    finally:
        upgrade(directory=DIRECTORY)

    with Session(database) as session:
        demo = session.get(
            Account, UUID("00000000-0000-4000-8000-000000000001")
        )
        assert (demo.email, demo.username) == (
            "lina@example.com", "demo_lina",
        )
        invited = {
            row.addressee: (row.status, row.addressee_account_id)
            for row in session.scalars(select(CareCircleInvitation))
        }
    assert invited == {
        "+966500000077": (
            "pending", UUID("00000000-0000-4000-8000-000000000002"),
        ),
        "+966500000088": ("cancelled", None),
    }

    downgrade(directory=DIRECTORY, revision="0076")
    try:
        with database.connect() as connection:
            numbers = connection.execute(
                text("SELECT invitee_phone_number FROM care_circle_invitation")
            ).scalars().all()
        assert "+966500000077" in numbers
    finally:
        upgrade(directory=DIRECTORY)
