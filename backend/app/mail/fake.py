import logging
import threading
from dataclasses import dataclass

from app.mail.base import EmailSender


logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class SentEmail:
    """One email the fake sender would have sent"""

    to: str
    subject: str
    text: str
    html: str


class FakeEmailSender(EmailSender):
    """Keeps each email in memory instead of sending it"""

    def __init__(self, log_subject: bool = False):
        self._log_subject = log_subject
        self._lock = threading.Lock()
        self.outbox: list[SentEmail] = []

    def send(self, to: str, subject: str, text: str, html: str) -> None:
        with self._lock:
            self.outbox.append(SentEmail(to, subject, text, html))
        if self._log_subject:
            logger.info("FAKE EMAIL (not sent) to=%s %s", to, subject)
        else:
            logger.info("FAKE EMAIL (not sent)")
