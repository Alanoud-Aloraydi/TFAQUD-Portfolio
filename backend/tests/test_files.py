"""The bucket of the photos and voice notes, and what counts as a photo."""

import base64
import hashlib
import struct
import zlib
from datetime import datetime, timezone
from urllib.parse import parse_qs, urlsplit
from uuid import UUID

import httpx
import pytest

from app.config import load_config
from app.config.values import ConfigError
from app.core.clock import ManualClock
from app.core.errors import ValidationFailed
from app.files import Bucket, create_bucket
from app.files.signature import signed_url
from app.photos.formats import photo_type

FILE = UUID("6f1c2b9e-3a4d-4c5e-8f70-1a2b3c4d5e6f")
SETTINGS = {
    "BUCKET_ENDPOINT": "https://s3.eu-central-003.backblazeb2.com",
    "BUCKET_NAME": "tfaqud",
    "BUCKET_REGION": "eu-central-003",
    "BUCKET_ACCESS_KEY_ID": "key",
    "BUCKET_SECRET_ACCESS_KEY": "secret",
}


def bucket(handler):
    return Bucket(
        endpoint=SETTINGS["BUCKET_ENDPOINT"], name="tfaqud",
        region=SETTINGS["BUCKET_REGION"], key_id="key", secret="secret",
        clock=ManualClock(datetime(2026, 12, 27, 9, tzinfo=timezone.utc)),
        client=httpx.Client(transport=httpx.MockTransport(handler)),
    )


def png(width=64, height=64):
    def chunk(kind, data):
        return (struct.pack(">I", len(data)) + kind + data
                + struct.pack(">I", zlib.crc32(kind + data)))

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    rows = zlib.compress((b"\x00" + b"\x07" * 4 * width) * height)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", rows) + chunk(b"IEND", b""))


def jpeg(width=64, height=64):
    app0 = b"\xff\xe0" + struct.pack(">H", 16) + b"JFIF" + b"\x00" * 10
    frame = (b"\xff\xc0" + struct.pack(">HBHHB", 11, 8, height, width, 1)
             + b"\x01\x11\x00")
    pixels = b"\xff\xda" + b"\x01" * 20
    return b"\xff\xd8" + app0 + frame + pixels + b"\xff\xd9"


def test_a_link_is_signed_as_the_amazon_example():
    """docs.aws.amazon.com/AmazonS3/latest/API/sigv4-query-string-auth"""
    link = signed_url(
        "GET", "https://examplebucket.s3.amazonaws.com/test.txt",
        region="us-east-1", key_id="AKIAIOSFODNN7EXAMPLE",
        secret="wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
        now=datetime(2013, 5, 24, tzinfo=timezone.utc), seconds=86400,
    )

    assert link.endswith(
        "&X-Amz-Signature=aeeed9bbccd4d02ee5c0109b86d86835"
        "f995330da4c265957d157751f604d404"
    )


def test_a_link_ends_after_five_minutes_and_hides_the_secret():
    link = urlsplit(bucket(None).link(FILE))

    assert link.path == f"/tfaqud/{FILE}"
    assert parse_qs(link.query)["X-Amz-Expires"] == ["300"]
    assert "secret" not in link.query


def test_a_file_is_sent_with_its_type_and_checksum():
    asked = []

    def answer(request):
        asked.append(request)
        return httpx.Response(200)

    assert bucket(answer).put(FILE, b"photo", "image/jpeg") is True
    assert asked[0].method == "PUT"
    assert asked[0].headers["Content-Type"] == "image/jpeg"
    assert asked[0].headers["Content-MD5"] == base64.b64encode(
        hashlib.md5(b"photo").digest()
    ).decode()


def test_a_bucket_that_refuses_or_does_not_answer_is_told():
    def unreachable(request):
        raise httpx.ConnectError("no network")

    refuses = bucket(lambda request: httpx.Response(403))
    assert refuses.put(FILE, b"photo", "image/jpeg") is False
    assert bucket(unreachable).delete(FILE) is False


def test_a_failing_bucket_is_left_alone_for_a_while():
    asked = []

    def broken(request):
        asked.append(request)
        return httpx.Response(500)

    failing = bucket(broken)
    for _ in range(5):
        failing.delete(FILE)

    assert len(asked) == 3


def test_without_settings_the_database_keeps_the_files():
    assert create_bucket({}, ManualClock()) is None
    assert create_bucket(SETTINGS, ManualClock()) is not None


@pytest.mark.parametrize("missing", list(SETTINGS))
def test_half_the_settings_stop_the_app(missing):
    with pytest.raises(ConfigError, match=missing):
        create_bucket({**SETTINGS, missing: None}, ManualClock())


def test_tests_never_use_the_bucket(monkeypatch):
    for name, value in SETTINGS.items():
        monkeypatch.setenv(name, value)

    assert create_bucket(load_config("testing"), ManualClock()) is None


def test_the_photos_of_the_app_are_taken():
    assert photo_type(jpeg()) == "image/jpeg"
    assert photo_type(png()) == "image/png"


NOT_PHOTOS = {
    "empty": b"",
    "text": b"not a photo at all, only some text in a file",
    "cut jpeg": jpeg()[:-2],
    "small jpeg": jpeg(width=32),
    "tall jpeg": jpeg(height=4000),
    "jpeg without a frame": b"\xff\xd8\xff" + b"\x00" * 40 + b"\xff\xd9",
    "cut png": png()[:-1],
    "small png": png(width=32),
    "too many bytes": jpeg() + b"\x00" * (4 * 1024 * 1024) + b"\xff\xd9",
}


@pytest.mark.parametrize("name", list(NOT_PHOTOS))
def test_anything_else_is_refused(name):
    with pytest.raises(ValidationFailed) as refused:
        photo_type(NOT_PHOTOS[name])

    assert refused.value.code == "invalid_photo"
