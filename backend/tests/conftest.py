import re
import socket

import pytest

from app import create_app
from app.core import metrics, resilience
from app.auth.otp_memory import InMemoryOtpStore
from app.care.authz import InMemoryCircleAccess
from app.core.clock import ManualClock
from app.users.store import InMemoryUserStore


@pytest.fixture(autouse=True)
def isolate_database_environment(monkeypatch):
    monkeypatch.delenv("DATABASE_URL", raising=False)
    monkeypatch.delenv("DATABASE_HOST", raising=False)


@pytest.fixture(autouse=True)
def isolate_email_environment(monkeypatch):
    monkeypatch.delenv("EMAIL_BACKEND", raising=False)
    monkeypatch.delenv("BREVO_API_KEY", raising=False)


@pytest.fixture(autouse=True)
def closed_breakers_and_no_counts():
    resilience.reset_all()
    metrics.reset()


@pytest.fixture(autouse=True)
def block_network(monkeypatch):

    def refuse(*args, **kwargs):
        raise AssertionError("A test tried to open a network connection.")

    monkeypatch.setattr(socket.socket, "connect", refuse)
    monkeypatch.setattr(socket, "create_connection", refuse)


@pytest.fixture
def clock():
    return ManualClock()


@pytest.fixture
def circle_access():
    return InMemoryCircleAccess()


@pytest.fixture
def otp_store():
    return InMemoryOtpStore()


@pytest.fixture
def user_store():
    return InMemoryUserStore()


@pytest.fixture
def app(clock, circle_access, otp_store, user_store):
    return create_app(
        "testing",
        clock=clock,
        circle_access=circle_access,
        otp_store=otp_store,
        user_store=user_store,
    )


@pytest.fixture
def client(app):
    return app.test_client()


@pytest.fixture
def mail(app):
    return app.extensions["email_sender"]


@pytest.fixture
def sessions(app):
    return app.extensions["session_service"]


@pytest.fixture
def signed_in_account(user_store, clock):
    user, _ = user_store.get_or_create_by_email(
        "noura@example.com", clock.now()
    )
    return user


@pytest.fixture
def signed_in(sessions, signed_in_account):
    return sessions.create_session(signed_in_account.id)


def bearer(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def code_sent_to(sender, email: str) -> str:
    """The code in the last email the fake sender kept for this address"""
    subject = [sent.subject for sent in sender.outbox if sent.to == email][-1]
    return re.search(r"[0-9]{6}$", subject).group()
