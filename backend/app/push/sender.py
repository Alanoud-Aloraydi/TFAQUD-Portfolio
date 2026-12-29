from collections.abc import Collection
from dataclasses import dataclass, field
from typing import Protocol


SENT = "sent"

NO_DEVICE = "no_device"

FAILED = "failed"


@dataclass(frozen=True)
class PushMessage:
    """What the phone shows: a title and a line"""

    title: str
    body: str
    kind: str
    target: tuple[tuple[str, str], ...] = ()
    thread: str | None = None
    category: str | None = None
    key: str | None = None  # the same each time this push is tried


class PushSender(Protocol):
    enabled: bool

    def send(
        self,
        account_id: str,
        message: PushMessage,
        phones: Collection[str] = (),
    ) -> str:
        ...

    def deleted_apps(self, account_id: str) -> set[str]:
        ...


class NoPushSender:
    """No push service is set up: nothing is sent"""

    enabled = False

    def send(
        self,
        account_id: str,
        message: PushMessage,
        phones: Collection[str] = (),
    ) -> str:
        """Send nothing"""
        return FAILED

    def deleted_apps(self, account_id: str) -> set[str]:
        """Knows of no phone"""
        return set()


@dataclass
class RecordingPushSender:
    """For tests: keeps what would be sent by account id"""

    enabled: bool = True
    sent: list = field(default_factory=list)
    no_device: set = field(default_factory=set)
    deleted: dict = field(default_factory=dict)
    asked: list = field(default_factory=list)
    phones: dict = field(default_factory=dict)

    def send(
        self,
        account_id: str,
        message: PushMessage,
        phones: Collection[str] = (),
    ) -> str:
        self.phones[account_id] = set(phones)
        if account_id in self.no_device:
            return NO_DEVICE
        self.sent.append((account_id, message))
        return SENT

    def to(self, account_id) -> list:
        """The messages kept for one account (its id as text or UUID)"""
        return [
            message for sent, message in self.sent if sent == str(account_id)
        ]

    def deleted_apps(self, account_id: str) -> set[str]:
        self.asked.append(account_id)
        return {str(one) for one in self.deleted.get(account_id, ())}
