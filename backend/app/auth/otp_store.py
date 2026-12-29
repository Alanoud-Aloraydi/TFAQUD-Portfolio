from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from datetime import datetime, timedelta


class AttemptsExhausted(Exception):
    """A challenge has no remaining verification attempts"""


@dataclass(frozen=True)
class OtpRequest:

    id: str
    email: str
    created_at: datetime
    wrong_tries: int = 0
    verified_at: datetime | None = None
    status: str = "pending"
    expires_at: datetime | None = None
    code_hash: str | None = None


@dataclass(frozen=True)
class OtpSend:

    id: str
    request_id: str
    email: str
    created_at: datetime
    sent_at: datetime | None = None
    status: str = "reserved"
    device_id: str | None = None
    client_ip: str | None = None


@dataclass(frozen=True)
class SendRules:
    """The limits on top of the email's own cap"""

    waits: tuple[int, ...] = ()
    device_id: str | None = None
    client_ip: str | None = None
    requester_window: timedelta = field(default=timedelta(hours=1))
    max_device_sends: int | None = None
    max_ip_sends: int | None = None


@dataclass(frozen=True)
class SendClaim:
    """A quota reservation or why and until when another send must wait"""

    granted: bool
    request_id: str | None = None
    send_id: str | None = None
    retry_at: datetime | None = None
    reason: str | None = None
    next_send_at: datetime | None = None


def judge_send(
    now: datetime,
    email_times: list[datetime],
    window: timedelta,
    max_sends: int,
    rules: SendRules,
    device_times: list[datetime] = (),
    ip_times: list[datetime] = (),
) -> tuple[datetime | None, str | None]:
    """When the next send must wait and why; (None None) when it may go"""
    email_times = sorted(email_times)
    if len(email_times) >= max_sends:
        return email_times[len(email_times) - max_sends] + window, "email"
    if rules.waits and email_times:
        wait = rules.waits[min(len(email_times), len(rules.waits)) - 1]
        ready = email_times[-1] + timedelta(seconds=wait)
        if now < ready:
            return ready, "wait"
    for times, cap, reason in (
        (device_times, rules.max_device_sends, "device"),
        (ip_times, rules.max_ip_sends, "ip"),
    ):
        if cap is not None and len(times) >= cap:
            times = sorted(times)
            return times[len(times) - cap] + rules.requester_window, reason
    return None, None


def next_send_at(
    now: datetime,
    email_times: list[datetime],
    window: timedelta,
    max_sends: int,
    rules: SendRules,
) -> datetime:
    """After a send at `now` the first moment the email may get another"""
    times = sorted([*email_times, now])
    if len(times) >= max_sends:
        return times[len(times) - max_sends] + window
    if rules.waits:
        wait = rules.waits[min(len(times), len(rules.waits)) - 1]
        return now + timedelta(seconds=wait)
    return now


class OtpStore(ABC):

    @abstractmethod
    def get_request(self, request_id: str) -> OtpRequest | None: ...

    @abstractmethod
    def claim_send(
        self,
        request_id: str | None,
        email: str,
        now: datetime,
        window_start: datetime,
        max_sends: int,
        *,
        max_tries: int | None = None,
        rules: SendRules | None = None,
    ) -> SendClaim:
        """Take one place in the email's limit if there is one"""

    @abstractmethod
    def release_send(self, send_id: str) -> None:
        """Release quota after a confirmed delivery failure; retain history"""

    @abstractmethod
    def mark_sent(
        self, send_id: str, at: datetime, expires_at: datetime, code_hash: str
    ) -> None:
        """Confirm delivery; only the last code sent works"""

    @abstractmethod
    def claim_try(self, request_id: str, max_tries: int) -> bool:
        ...

    @abstractmethod
    def mark_verified(self, request_id: str, at: datetime) -> bool:
        """Close the request because its code was accepted"""
