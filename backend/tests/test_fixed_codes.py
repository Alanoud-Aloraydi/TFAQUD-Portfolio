import pytest

from app import create_app
from app.config import load_config
from app.config.values import ConfigError, emails_from_env
from app.demo_data.people import DEMO_EMAILS, REQUEST_DEMO_EMAIL

TEAM = "team@example.org"
REVIEWER = "reviewer@example.org"
OTHER = "someone@example.org"

SETTINGS = {
    "DEMO_SIGN_IN_CODE": "246810",
    "DEMO_SIGN_IN_EMAILS": (TEAM,),
    "REVIEW_SIGN_IN_CODE": "135790",
    "REVIEW_SIGN_IN_EMAILS": (REVIEWER,),
}


def sign_in(client, email, code):
    asked = client.post("/api/v1/auth/request-code", json={"login": email})
    vid = asked.get_json()["verification_id"]
    return client.post(
        "/api/v1/auth/verify-code", json={"verification_id": vid, "code": code}
    ).status_code


@pytest.fixture
def fixed():
    return create_app("testing", overrides=SETTINGS)


@pytest.mark.parametrize(
    "email, code",
    [
        (DEMO_EMAILS[0], "246810"),
        (REQUEST_DEMO_EMAIL, "246810"),
        (TEAM, "246810"),
        (REVIEWER, "135790"),
    ],
)
def test_a_known_address_gets_no_email_and_takes_its_code(fixed, email, code):
    client = fixed.test_client()

    assert sign_in(client, email, "000000") == 422
    assert sign_in(client, email, code) == 200
    assert fixed.extensions["email_sender"].outbox == []


@pytest.mark.parametrize("email", [OTHER, REVIEWER])
def test_the_demo_code_opens_no_other_account(fixed, email):
    assert sign_in(fixed.test_client(), email, "246810") == 422


def test_without_the_codes_everyone_gets_an_email():
    app = create_app("testing", overrides={"DEMO_SIGN_IN_EMAILS": (TEAM,)})

    assert sign_in(app.test_client(), TEAM, "246810") == 422
    assert app.extensions["email_sender"].outbox[0].to == TEAM


@pytest.mark.parametrize("code", ["12345", "1234567", "abcdef", "١٢٣٤٥٦"])
@pytest.mark.parametrize("name", ["DEMO_SIGN_IN_CODE", "REVIEW_SIGN_IN_CODE"])
def test_a_fixed_code_must_be_six_digits(name, code):
    with pytest.raises(ConfigError, match="six digits"):
        load_config("testing", {**SETTINGS, name: code})


@pytest.mark.parametrize("left", ["REVIEW_SIGN_IN_CODE",
                                  "REVIEW_SIGN_IN_EMAILS"])
def test_half_of_the_review_settings_stops_the_start(left):
    with pytest.raises(ConfigError, match="go together"):
        load_config("testing", {**SETTINGS, left: None})


def test_production_allows_the_reviewers_and_refuses_the_demo(monkeypatch):
    monkeypatch.setenv("SECRET_KEY", "x" * 64)
    monkeypatch.setenv("REVIEW_SIGN_IN_EMAILS", " Reviewer@Example.org ")
    monkeypatch.setenv("REVIEW_SIGN_IN_CODE", "135790")
    assert load_config("production")["REVIEW_SIGN_IN_EMAILS"] == (REVIEWER,)

    monkeypatch.setenv("DEMO_SIGN_IN_CODE", "246810")
    with pytest.raises(ConfigError, match="production"):
        load_config("production")


def test_the_emails_come_once_each_in_their_order(monkeypatch):
    monkeypatch.setenv("SOME", f" {TEAM}, {TEAM.upper()} ,,{OTHER}")

    assert emails_from_env("SOME") == (TEAM, OTHER)
    assert emails_from_env("NOT_SET") == ()


def test_a_wrong_email_stops_the_start_without_repeating_it(monkeypatch):
    monkeypatch.setenv("SOME", f"{TEAM},secret-name")

    with pytest.raises(ConfigError) as refused:
        emails_from_env("SOME")

    assert "secret-name" not in str(refused.value)
