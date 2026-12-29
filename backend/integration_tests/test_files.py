"""Photos and voice notes from the upload to the bucket, on PostgreSQL."""

from pathlib import Path

import pytest
from flask_migrate import downgrade, upgrade
from sqlalchemy import func, select, text

from app.core.database import db, transaction
from app.files.service import tidy_files
from app.models import AccountPhoto, StoredFile
from integration_tests.helpers import Api, error_code, offline_circle
from integration_tests.test_appointment_outcomes import BASE, book, change
from integration_tests.test_appointment_outcomes import morning  # noqa: F401
from tests.test_files import jpeg, png

MINE = "/api/v1/accounts/me/photo"
AUDIO = b"\x00\x00\x00\x18ftypM4A voice note"


class FakeBucket:
    """Keeps the files in memory and can be out of reach."""

    def __init__(self):
        self.files = {}
        self.down = False

    def link(self, file_id):
        return f"https://bucket.test/{file_id}?signed"

    def put(self, file_id, data, content_type):
        if not self.down:
            self.files[file_id] = (data, content_type)
        return not self.down

    def delete(self, file_id):
        if not self.down:
            self.files.pop(file_id, None)
        return not self.down


@pytest.fixture
def bucket(database_app, monkeypatch):
    fake = FakeBucket()
    monkeypatch.setitem(database_app.extensions, "bucket", fake)
    return fake


@pytest.fixture
def me(database_app, account):
    return Api(database_app, account())


def upload(api, url, data, content_type="image/jpeg"):
    return api.client.put(
        url, data=data, content_type=content_type, headers=api.headers
    )


def rows():
    """The files as (id, whether the database still holds the bytes)."""
    with transaction() as session:
        return session.execute(
            select(StoredFile.id, StoredFile.data.is_not(None))
        ).all()


def test_without_a_bucket_the_database_keeps_the_photo(me):
    assert upload(me, MINE, jpeg()).status_code == 200

    photo = me.get(MINE)

    assert photo.status_code == 200
    assert photo.data == jpeg()
    assert photo.mimetype == "image/jpeg"
    assert photo.headers["Cache-Control"] == "private, no-cache"
    assert [kept for _, kept in rows()] == [True]


def test_with_a_bucket_the_photo_is_read_from_a_short_link(me, bucket):
    upload(me, MINE, jpeg())

    [(file_id, kept)] = rows()
    photo = me.get(MINE)

    assert kept is False
    assert bucket.files[file_id] == (jpeg(), "image/jpeg")
    assert photo.status_code == 302
    assert photo.headers["Location"] == bucket.link(file_id)


def test_a_photo_the_phone_has_is_not_sent_again(me, bucket):
    upload(me, MINE, jpeg())
    known = me.get(MINE).headers["ETag"]
    asks = {**me.headers, "If-None-Match": known}

    assert me.client.get(MINE, headers=asks).status_code == 304
    upload(me, MINE, png(), "image/png")
    assert me.client.get(MINE, headers=asks).status_code == 302


def test_a_bucket_out_of_reach_loses_nothing(me, bucket):
    bucket.down = True
    assert upload(me, MINE, jpeg()).status_code == 200
    assert me.get(MINE).data == jpeg()

    bucket.down = False
    tidy_files()

    assert [kept for _, kept in rows()] == [False]
    assert me.get(MINE).status_code == 302


def test_a_replaced_and_a_removed_photo_leave_the_bucket(me, bucket):
    upload(me, MINE, jpeg())
    [(first, _)] = rows()
    upload(me, MINE, jpeg(width=80))
    [(second, _)] = rows()
    assert set(bucket.files) == {second} != {first}

    me.delete("/api/v1/accounts/me/avatar")

    assert rows() == []
    assert bucket.files == {}
    assert error_code(me.get(MINE), 404) == "not_found"


def test_an_unused_file_waits_for_a_bucket_out_of_reach(me, bucket):
    upload(me, MINE, jpeg())
    bucket.down = True
    me.delete("/api/v1/accounts/me/avatar")
    assert len(rows()) == 1

    bucket.down = False
    tidy_files()

    assert rows() == []
    assert bucket.files == {}


def test_the_photo_of_a_deleted_account_leaves_the_bucket(me, bucket):
    upload(me, MINE, jpeg())
    with transaction() as session:
        session.execute(text("DELETE FROM account"))

    tidy_files()

    assert bucket.files == {}


def test_a_photo_changed_while_it_moved_is_not_left_behind(me, bucket):
    bucket.down = True
    upload(me, MINE, jpeg())
    bucket.down = False
    put = bucket.put

    def dropped_meanwhile(file_id, data, content_type):
        with transaction() as session:
            session.execute(text("DELETE FROM account_photo"))
            session.execute(text("DELETE FROM stored_file"))
        return put(file_id, data, content_type)

    bucket.put = dropped_meanwhile
    tidy_files()

    assert bucket.files == {}


def test_a_voice_note_goes_the_same_way(
    database_app, database, account, morning, bucket  # noqa: F811
):
    owner = account()
    api = Api(database_app, owner)
    base = BASE.format(offline_circle(database, owner).id)
    visit = book(api, base, "2026-11-09")
    morning.advance(hours=3)
    assert change(api, base, visit, "completed").status_code == 200
    url = f"{base}/{visit['id']}/visit"

    saved = upload(api, f"{url}/audio", AUDIO, "audio/mp4")
    assert saved.get_json()["visit"]["has_audio"] is True
    assert api.get(f"{url}/audio").status_code == 302
    assert list(bucket.files.values()) == [(AUDIO, "audio/mp4")]

    removed = api.delete(f"{url}/audio")
    assert removed.get_json()["visit"]["has_audio"] is False
    assert bucket.files == {}


def test_the_photos_there_survive_the_migration_both_ways(me):
    directory = str(Path(__file__).resolve().parents[1] / "migrations")
    upload(me, MINE, png(), "image/png")
    db.session.remove()

    downgrade(directory=directory, revision="0074")
    try:
        with db.engine.connect() as connection:
            old = connection.scalar(text("SELECT data FROM account_photo"))
    finally:
        upgrade(directory=directory)

    assert bytes(old) == png()
    assert me.get(MINE).data == png()
    with transaction() as session:
        assert session.scalar(select(func.count(AccountPhoto.file_id))) == 1


def test_the_migration_back_waits_for_the_files_in_the_bucket(me, bucket):
    directory = str(Path(__file__).resolve().parents[1] / "migrations")
    upload(me, MINE, jpeg())
    db.session.remove()

    # Flask-Migrate says why and stops the command
    with pytest.raises(SystemExit):
        downgrade(directory=directory, revision="0074")

    assert me.get(MINE).status_code == 302
