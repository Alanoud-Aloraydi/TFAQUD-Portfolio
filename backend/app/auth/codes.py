import hashlib
import hmac
import math
import secrets
from collections.abc import Mapping
from dataclasses import dataclass
from datetime import timedelta

from app.auth.otp_store import (
    AttemptsExhausted,
    OtpRequest,
    OtpStore,
    SendRules,
)
from app.core import metrics
from app.core.errors import (
    NotFound,
    ServiceUnavailable,
    TooManyRequests,
    ValidationFailed,
)
from app.mail import EmailDeliveryError, EmailSender, code_email


CODE_LENGTH = 6

SEND_WINDOW = timedelta(hours=24)


@dataclass(frozen=True)
class CodeSent:

    request_id: str
    resend_after_seconds: int  # until the email may get one more code


@dataclass(frozen=True)
class CodeLimits:
    """How long a code lives and how often one may be asked for"""

    valid_seconds: int
    max_wrong_tries: int
    max_sends_per_day: int
    resend_waits: tuple[int, ...] = ()
    max_sends_per_device_hour: int | None = None
    max_sends_per_ip_hour: int | None = None


class CodeService:
    """Emails sign-in codes and checks them; only their hashes are kept"""

    def __init__(
        self,
        otp_store: OtpStore,
        email_sender: EmailSender,
        clock,
        *,
        secret: str,
        limits: CodeLimits,
        fixed_codes: Mapping[str, str] | None = None,
    ):
        self._otp = otp_store
        self._emails = email_sender
        self._clock = clock
        self._secret = secret.encode()
        self._limits = limits
        self._valid_for = timedelta(seconds=limits.valid_seconds)
        # The demo and the store reviewers get no email
        self._fixed = dict(fixed_codes or {})

    def send(
        self,
        email: str,
        verification_id: str | None = None,
        *,
        device_id: str | None = None,
        client_ip: str | None = None,
    ) -> CodeSent:
        """Email a code and say when this address may get one more"""
        now = self._clock.now()
        claim = self._claim(email, verification_id, now, SendRules(
            waits=self._limits.resend_waits,
            device_id=device_id,
            client_ip=client_ip,
            max_device_sends=self._limits.max_sends_per_device_hour,
            max_ip_sends=self._limits.max_sends_per_ip_hour,
        ))
        if not claim.granted:
            wait = claim.retry_at - now
            too_soon = claim.reason == "wait"
            raise TooManyRequests(
                "Wait before asking for another code.",
                code="resend_wait" if too_soon else "too_many_codes",
                retry_after=max(1, math.ceil(wait.total_seconds())),
            )
        code = self._deliver(email, claim.send_id)
        sent_at = self._clock.now()
        self._otp.mark_sent(
            claim.send_id,
            sent_at,
            sent_at + self._valid_for,
            self._hash(claim.request_id, code),
        )
        ready = claim.next_send_at or now
        return CodeSent(
            request_id=claim.request_id,
            resend_after_seconds=max(
                0, math.ceil((ready - now).total_seconds())
            ),
        )

    def _claim(self, email, verification_id, now, rules):
        try:
            return self._otp.claim_send(
                verification_id,
                email,
                now,
                now - SEND_WINDOW,
                self._limits.max_sends_per_day,
                max_tries=self._limits.max_wrong_tries,
                rules=rules,
            )
        except AttemptsExhausted:
            raise _no_tries_left() from None
        except KeyError:
            raise NotFound(code="verification_not_found") from None

    def _deliver(self, email: str, send_id: str) -> str:
        fixed = self._fixed.get(email)
        if fixed is not None:
            return fixed
        code = f"{secrets.randbelow(10**CODE_LENGTH):0{CODE_LENGTH}d}"
        minutes = self._limits.valid_seconds // 60
        try:
            self._emails.send(email, **code_email(code, minutes))
        except EmailDeliveryError as error:
            metrics.increment("sign_in.code_not_sent")
            if error.rejected:
                self._otp.release_send(send_id)
            raise ServiceUnavailable(
                "The code could not be sent. Try again.",
                code="email_unavailable",
            ) from None
        metrics.increment("sign_in.code_sent")
        return code

    def check(self, verification_id: str, code: str) -> OtpRequest:
        """The open request this code belongs to; a wrong code uses a try"""
        self._open(verification_id)
        if not self._otp.claim_try(
            verification_id, self._limits.max_wrong_tries
        ):
            self._open(verification_id)
            raise _no_tries_left()
        # Read after the try so a code resent meanwhile counts
        request = self._open(verification_id)
        given = self._hash(request.id, code)
        if not hmac.compare_digest(request.code_hash, given):
            metrics.increment("sign_in.invalid_code")
            raise ValidationFailed(
                "The code is not correct.", code="invalid_code"
            )
        return request

    def finish(self, request: OtpRequest) -> None:
        """Close the request so its code works once"""
        if not self._otp.mark_verified(request.id, self._clock.now()):
            raise _already_used()

    def _open(self, verification_id: str) -> OtpRequest:
        request = self._otp.get_request(verification_id)
        if request is not None and request.verified_at is not None:
            raise _already_used()
        if request is None or request.status != "pending":
            raise NotFound(
                "There is no open request with this id. Start again.",
                code="verification_not_found",
            )
        if (
            request.expires_at is None
            or self._clock.now() > request.expires_at
        ):
            raise ValidationFailed(
                "The code has expired. Ask for a new one.", code="code_expired"
            )
        return request

    def _hash(self, request_id: str, code: str) -> str:
        message = f"{request_id}:{code}".encode()
        return hmac.new(self._secret, message, hashlib.sha256).hexdigest()


def _no_tries_left() -> TooManyRequests:
    return TooManyRequests(
        "This request has no tries left. Start a new one.",
        code="too_many_attempts",
    )


def _already_used() -> ValidationFailed:
    return ValidationFailed(
        "This request is already finished. Start again.",
        code="code_already_used",
    )
