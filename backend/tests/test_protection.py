"""The limits and headers of every request."""

import pytest

from app import create_app
from app.core.protection import MAX_JSON_BYTES
from app.core.rate_limit import RateLimiter
from app.photos.formats import MAX_PHOTO_BYTES
from tests.test_errors import assert_error_shape

HEALTH = "/api/v1/health"
REFRESH = "/api/v1/auth/refresh"
SESSION = "/api/v1/auth/session"
SECRET = "a-secret-key-that-is-long-enough-for-staging"


class Timer:
    def __init__(self):
        self.now = 0.0

    def __call__(self):
        return self.now


def test_a_caller_past_the_burst_waits_and_then_goes_on():
    timer = Timer()
    limiter = RateLimiter(per_minute=60, burst=2, timer=timer)

    assert [limiter.wait_for("a") for _ in range(3)] == [0, 0, 1]
    timer.now += 1
    assert limiter.wait_for("a") == 0


def test_one_caller_does_not_use_up_the_requests_of_another():
    limiter = RateLimiter(per_minute=60, burst=1, timer=Timer())

    assert limiter.wait_for("a") == 0
    assert limiter.wait_for("a") > 0
    assert limiter.wait_for("b") == 0


def test_callers_who_left_are_forgotten():
    timer = Timer()
    limiter = RateLimiter(per_minute=60, burst=5, timer=timer)
    for caller in range(100):
        limiter.wait_for(str(caller))

    timer.now += 60
    limiter.wait_for("new")

    assert len(limiter._buckets) == 1


@pytest.mark.parametrize("url", [HEALTH, "/privacy", "/no-such-page"])
def test_every_answer_has_the_security_headers(client, url):
    headers = client.get(url).headers

    assert headers["X-Content-Type-Options"] == "nosniff"
    assert "frame-ancestors 'none'" in headers["Content-Security-Policy"]
    assert "Strict-Transport-Security" not in headers


def test_a_public_server_asks_browsers_for_https_only():
    app = create_app("staging", {"SECRET_KEY": SECRET})

    headers = app.test_client().get(HEALTH).headers

    assert headers["Strict-Transport-Security"].startswith("max-age=")


def test_a_json_body_too_big_is_refused(client):
    response = client.post(
        REFRESH, json={"refresh_token": "x" * MAX_JSON_BYTES}
    )

    assert_error_shape(response, 413, "payload_too_large")


def test_a_photo_may_be_bigger_than_a_json_body_but_not_without_end(
    app, client
):
    from app.core.protection import uploaded_bytes

    @app.put("/photo")
    def photo():
        return {"size": len(uploaded_bytes(MAX_PHOTO_BYTES))}

    fits = client.put("/photo", data=b"x" * MAX_PHOTO_BYTES)
    too_big = client.put("/photo", data=b"x" * (MAX_PHOTO_BYTES + 1))

    assert fits.json == {"size": MAX_PHOTO_BYTES}
    assert_error_shape(too_big, 413, "payload_too_large")


def test_a_network_that_asks_too_often_is_told_to_wait():
    app = create_app("testing", {"REQUESTS_PER_MINUTE_NETWORK": 1})
    client = app.test_client()
    body = {"refresh_token": "unknown"}

    first = client.post(REFRESH, json=body)
    second = client.post(REFRESH, json=body)

    assert first.status_code == 401
    assert_error_shape(second, 429, "too_many_requests")
    assert int(second.headers["Retry-After"]) > 0


def test_an_account_that_asks_too_often_is_told_to_wait():
    app = create_app("testing", {"REQUESTS_PER_MINUTE_ACCOUNT": 1})
    issued = app.extensions["session_service"].create_session("account")
    headers = {"Authorization": f"Bearer {issued.access_token}"}
    client = app.test_client()

    client.get(SESSION, headers=headers)
    second = client.get(SESSION, headers=headers)

    assert_error_shape(second, 429, "too_many_requests")
