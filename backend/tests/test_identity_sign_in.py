from datetime import UTC, datetime, timedelta
from types import SimpleNamespace

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from cryptography.hazmat.primitives.serialization import (
    Encoding,
    NoEncryption,
    PrivateFormat,
)

from app import create_app
from app.auth.apple_tokens import AppleTokens, create_apple_tokens
from app.config import load_config
from app.config.values import ConfigError
from tests.conftest import bearer, code_sent_to

GOOGLE = "web-client.apps.googleusercontent.com"
APPLE = "com.tfaqud.tfaqud"
GMAIL = "noura@gmail.com"

CLAIMS = {
    "google": {"iss": "https://accounts.google.com", "aud": GOOGLE},
    "apple": {"iss": "https://appleid.apple.com", "aud": APPLE},
}

KEY = rsa.generate_private_key(public_exponent=65537, key_size=2048)
OTHER_KEY = rsa.generate_private_key(public_exponent=65537, key_size=2048)


@pytest.fixture
def idp(monkeypatch):
    """The app with both providers, whose keys come from no network"""
    monkeypatch.setattr(
        jwt.PyJWKClient,
        "get_signing_key_from_jwt",
        lambda *_: SimpleNamespace(key=KEY.public_key()),
    )
    return create_app("testing", overrides={"GOOGLE_CLIENT_ID": GOOGLE})


def id_token(provider="google", *, key=KEY, **changes):
    now = datetime.now(UTC)
    claims = {
        **CLAIMS[provider],
        "sub": "person-1",
        "email": GMAIL,
        "email_verified": True,
        "iat": now,
        "exp": now + timedelta(minutes=5),
        **changes,
    }
    return jwt.encode(claims, key, algorithm="RS256")


def sign_in(app, provider="google", token=None, **more):
    return app.test_client().post("/api/v1/auth/identity", json={
        "provider": provider, "id_token": token or id_token(provider), **more,
    })


def error_code(response):
    return response.status_code, response.get_json()["error"]["code"]


@pytest.mark.parametrize("provider", ["google", "apple"])
def test_a_person_the_provider_knows_gets_a_session(idp, provider):
    signed_in = sign_in(idp, provider)

    assert signed_in.status_code == 200, signed_in.get_json()
    body = signed_in.get_json()
    assert body["account"]["email"] == GMAIL
    session = idp.test_client().get(
        "/api/v1/auth/session", headers=bearer(body["access_token"])
    )
    assert session.status_code == 200


def test_every_way_in_opens_the_same_account(idp):
    client = idp.test_client()
    asked = client.post("/api/v1/auth/request-code", json={"login": GMAIL})
    code = code_sent_to(idp.extensions["email_sender"], GMAIL)
    first = client.post("/api/v1/auth/verify-code", json={
        "verification_id": asked.get_json()["verification_id"], "code": code,
    })

    ids = {
        answer.get_json()["account"]["id"]
        for answer in (first, sign_in(idp), sign_in(idp, "apple"))
    }

    assert len(ids) == 1


def test_a_person_who_changed_their_email_keeps_their_account(idp):
    first = sign_in(idp).get_json()["account"]["id"]

    changed = id_token(email="new@gmail.com")

    assert sign_in(idp, token=changed).get_json()["account"]["id"] == first


@pytest.mark.parametrize(
    "token",
    [
        id_token(key=OTHER_KEY),
        id_token(aud="another-app"),
        id_token(iss="https://evil.example"),
        id_token(exp=datetime.now(UTC) - timedelta(minutes=5)),
        id_token("apple"),
        "not-a-token",
    ],
    ids=["signature", "audience", "issuer", "expired", "provider", "text"],
)
def test_a_token_that_is_not_ours_is_refused(idp, token):
    answer = sign_in(idp, token=token)

    assert error_code(answer) == (422, "identity_rejected")


@pytest.mark.parametrize(
    "changes",
    [
        {"email": "noura@company.example"},
        {"email_verified": False},
        {"email": None},
    ],
)
def test_an_address_google_cannot_vouch_for_needs_a_code(idp, changes):
    answer = sign_in(idp, token=id_token(**changes))

    assert error_code(answer) == (422, "email_code_needed")


def test_a_company_address_google_manages_is_trusted(idp):
    token = id_token(email="noura@company.example", hd="company.example")

    assert sign_in(idp, token=token).status_code == 200


def test_apple_writes_a_verified_email_as_text(idp):
    token = id_token("apple", email_verified="true")

    assert sign_in(idp, "apple", token).status_code == 200


def test_without_a_client_id_there_is_no_google(app):
    assert error_code(sign_in(app)) == (404, "identity_unavailable")


def test_an_unreachable_provider_says_try_again(idp, monkeypatch):
    def down(*_):
        raise jwt.PyJWKClientConnectionError("no network")

    monkeypatch.setattr(jwt.PyJWKClient, "get_signing_key_from_jwt", down)

    assert error_code(sign_in(idp)) == (503, "identity_unavailable")


APPLE_KEY = ec.generate_private_key(ec.SECP256R1())


def apple_tokens(clock, answer):
    asked = []

    def handler(request):
        asked.append((request.url.path, dict(httpx.QueryParams(
            request.read().decode()
        ))))
        return answer

    tokens = AppleTokens(
        client_id=APPLE,
        team_id="TEAM",
        key_id="KEY",
        private_key=APPLE_KEY,
        clock=clock,
        client=httpx.Client(transport=httpx.MockTransport(handler)),
    )
    return tokens, asked


def test_apples_token_is_got_and_later_ended(clock):
    tokens, asked = apple_tokens(
        clock, httpx.Response(200, json={"refresh_token": "r"})
    )

    assert tokens.exchange("the-code") == "r"
    tokens.revoke("r")

    [(got, code), (ended, token)] = asked
    assert (got, code["code"]) == ("/auth/token", "the-code")
    assert (ended, token["token"]) == ("/auth/revoke", "r")
    assert jwt.get_unverified_header(token["client_secret"])["kid"] == "KEY"


def test_a_refusal_of_apple_stops_nothing(clock):
    tokens, _ = apple_tokens(clock, httpx.Response(400))

    assert tokens.exchange("the-code") is None
    tokens.revoke("r")


def test_apples_token_is_kept_for_the_day_the_account_ends(idp, monkeypatch):
    apple = SimpleNamespace(exchange=lambda code: "r", revoke=None)
    store = idp.extensions["user_store"]
    monkeypatch.setattr(idp.extensions["sign_in_service"], "_apple", apple)

    body = sign_in(idp, "apple", authorization_code="c").get_json()

    assert store.identity_tokens(body["account"]["id"]) == ["r"]


def test_half_of_apples_key_stops_the_start(clock):
    pem = APPLE_KEY.private_bytes(
        Encoding.PEM, PrivateFormat.PKCS8, NoEncryption()
    ).decode()
    whole = {
        "APPLE_TEAM_ID": "T", "APPLE_KEY_ID": "K", "APPLE_PRIVATE_KEY": pem,
    }

    assert create_apple_tokens(load_config("testing"), clock) is None
    assert create_apple_tokens(load_config("testing", whole), clock)
    with pytest.raises(ConfigError, match="APPLE_KEY_ID"):
        create_apple_tokens(
            load_config("testing", {**whole, "APPLE_KEY_ID": None}), clock
        )
