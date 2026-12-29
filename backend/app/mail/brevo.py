import logging

import httpx

from app.core.resilience import CircuitBreaker
from app.mail.base import EmailDeliveryError, EmailSender


logger = logging.getLogger(__name__)

BREVO_URL = "https://api.brevo.com/v3/smtp/email"

SENDER_NAME = "تفقُد"

TIMEOUT_SECONDS = 10


class BrevoEmailSender(EmailSender):
    """Sends through Brevo's HTTPS API; Render's free plan blocks SMTP"""

    def __init__(
        self,
        *,
        api_key: str,
        sender: str,
        client: httpx.Client | None = None,
        breaker: CircuitBreaker | None = None,
    ):
        self._headers = {"api-key": api_key}
        self._sender = sender
        self._client = client or httpx.Client(timeout=TIMEOUT_SECONDS)
        self._breaker = breaker or CircuitBreaker("brevo")

    def send(self, to: str, subject: str, text: str, html: str) -> None:
        if not self._breaker.allow():
            raise EmailDeliveryError(
                "Brevo failed several times and was not called.",
                rejected=True,
            )
        body = {
            "sender": {"name": SENDER_NAME, "email": self._sender},
            "to": [{"email": to}],
            "subject": subject,
            "textContent": text,
            "htmlContent": html,
        }
        try:
            answer = self._client.post(
                BREVO_URL, headers=self._headers, json=body
            )
        except httpx.HTTPError as error:
            self._breaker.record_failure()
            name = type(error).__name__
            logger.warning("Brevo gave no answer (%s)", name)
            raise EmailDeliveryError(f"No answer ({name}).") from None
        if answer.status_code >= 500:
            self._breaker.record_failure()
        else:
            self._breaker.record_success()
        if answer.is_success:
            return
        logger.warning("Brevo refused an email: HTTP %s", answer.status_code)
        raise EmailDeliveryError(
            f"Brevo answered HTTP {answer.status_code}.",
            rejected=answer.is_client_error,
        )
