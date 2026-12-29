import socket

import httpx
import pytest

from app import create_app
from app.config import load_config
from app.config.values import ConfigError
from app.mail import (
    BrevoEmailSender,
    EmailDeliveryError,
    FakeEmailSender,
    code_email,
    create_email_sender,
)

EMAIL = "noura@example.com"

BREVO = {
    "EMAIL_BACKEND": "brevo",
    "BREVO_API_KEY": "k" * 30,
    "EMAIL_FROM": "codes@tfaqud.example",
}


def brevo(answer):
    """The real sender over a provider that answers this way"""
    asked = []

    def handler(request):
        asked.append(request)
        if isinstance(answer, Exception):
            raise answer
        return httpx.Response(answer)

    client = httpx.Client(transport=httpx.MockTransport(handler))
    sender = BrevoEmailSender(
        api_key="key", sender="codes@tfaqud.example", client=client
    )
    return sender, asked


def send(sender):
    sender.send(EMAIL, **code_email("012345", 5))


def test_the_email_carries_the_code_and_how_long_it_lives():
    message = code_email("012345", 5)

    assert message["subject"].endswith("012345")
    for body in (message["text"], message["html"]):
        assert "012345" in body
        assert "5 دقائق" in body


def test_brevo_gets_one_email_for_one_person():
    sender, asked = brevo(201)

    send(sender)

    [request] = asked
    body = request.read().decode()
    assert str(request.url) == "https://api.brevo.com/v3/smtp/email"
    assert request.headers["api-key"] == "key"
    assert '"to":[{"email":"noura@example.com"}]' in body
    assert '"email":"codes@tfaqud.example"' in body


@pytest.mark.parametrize(
    "answer, rejected",
    [
        (400, True),
        (401, True),
        (429, True),
        (500, False),
        (httpx.ReadTimeout("slow"), False),
    ],
)
def test_a_failed_email_says_whether_it_may_still_have_left(answer, rejected):
    sender, _ = brevo(answer)

    with pytest.raises(EmailDeliveryError) as failed:
        send(sender)

    assert failed.value.rejected is rejected


def test_a_failure_logs_neither_the_address_nor_the_code(caplog):
    sender, _ = brevo(400)

    with caplog.at_level("INFO"), pytest.raises(EmailDeliveryError):
        send(sender)

    assert EMAIL not in caplog.text
    assert "012345" not in caplog.text


def test_brevo_is_left_alone_after_failing_again_and_again():
    sender, asked = brevo(500)
    for _ in range(10):
        with pytest.raises(EmailDeliveryError) as failed:
            send(sender)

    assert len(asked) < 10
    assert failed.value.rejected is True


@pytest.mark.parametrize("log_subject", [True, False])
def test_the_fake_logs_the_code_only_when_told_to(caplog, log_subject):
    with caplog.at_level("INFO"):
        send(FakeEmailSender(log_subject=log_subject))

    assert ("012345" in caplog.text) is log_subject


def test_tests_cannot_open_a_network_connection():
    with pytest.raises(AssertionError, match="network connection"):
        socket.create_connection(("example.com", 80))


def test_the_testing_environment_only_has_the_fake(monkeypatch):
    monkeypatch.setenv("EMAIL_BACKEND", "brevo")
    monkeypatch.setenv("BREVO_API_KEY", "a-real-looking-key")

    app = create_app("testing")

    assert isinstance(app.extensions["email_sender"], FakeEmailSender)
    assert app.config["BREVO_API_KEY"] is None
    with pytest.raises(ConfigError, match="only use the fake"):
        create_app("testing", overrides=BREVO)


def test_production_refuses_the_fake_sender(monkeypatch):
    monkeypatch.setenv("SECRET_KEY", "x" * 40)

    with pytest.raises(ConfigError, match="cannot be used in production"):
        create_app("production")


@pytest.mark.parametrize(
    "change, message",
    [
        ({"EMAIL_BACKEND": "pigeon"}, "Unknown EMAIL_BACKEND"),
        ({"BREVO_API_KEY": None}, "BREVO_API_KEY"),
        ({"EMAIL_FROM": None}, "EMAIL_FROM"),
    ],
)
def test_a_wrong_setting_stops_the_start(change, message):
    with pytest.raises(ConfigError, match=message):
        create_app("development", overrides={**BREVO, **change})


def test_production_sends_with_brevo():
    config = load_config("production", {"SECRET_KEY": "x" * 40, **BREVO})

    assert isinstance(create_email_sender(config), BrevoEmailSender)
