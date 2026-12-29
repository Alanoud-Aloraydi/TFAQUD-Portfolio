import threading
import uuid
from abc import ABC, abstractmethod
from dataclasses import dataclass, replace
from datetime import date, datetime

from app.core.errors import Conflict
from app.legal.policy import POLICY_VERSION


@dataclass(frozen=True)
class User:

    id: str
    created_at: datetime
    email: str | None = None  # None only for an account from before emails
    username: str | None = None
    phone_number: str | None = None
    first_name: str | None = None
    last_name: str | None = None
    display_name: str | None = None
    app_mode: str | None = None
    birth_date: date | None = None
    city: str | None = None
    accepted_policy: str | None = None

    @property
    def profile_complete(self) -> bool:
        return bool(self.first_name and self.last_name and self.display_name)

    def to_dict(self) -> dict:
        """The user as the API returns it"""
        return {
            "id": self.id,
            "email": self.email,
            "username": self.username,
            "phone_number": self.phone_number,
            "first_name": self.first_name,
            "last_name": self.last_name,
            "display_name": self.display_name,
            "profile_complete": self.profile_complete,
            "policy_version": POLICY_VERSION,
            "policy_accepted": self.accepted_policy == POLICY_VERSION,
            "app_mode": self.app_mode,
            "birth_date": (
                self.birth_date.isoformat() if self.birth_date else None
            ),
            "city": self.city,
        }


def email_taken() -> Conflict:
    return Conflict("Another account has this email.", code="email_taken")


def username_taken() -> Conflict:
    return Conflict(
        "Another account has this username.", code="username_taken"
    )


class UserStore(ABC):

    @abstractmethod
    def get_or_create_by_email(
        self, email: str, now: datetime
    ) -> tuple[User, bool]:
        """The account of a verified email made when there is none"""

    @abstractmethod
    def get(self, user_id: str) -> User | None: ...

    @abstractmethod
    def find_by_username(self, username: str) -> User | None: ...

    @abstractmethod
    def find_by_identity(self, provider: str, subject: str) -> User | None: ...

    @abstractmethod
    def link_identity(
        self,
        user_id: str,
        provider: str,
        subject: str,
        refresh_token: str | None,
    ) -> None:
        """Let this Google or Apple person sign in to the account"""

    @abstractmethod
    def identity_tokens(self, user_id: str) -> list[str]:
        """The tokens Apple must end when the account goes"""

    @abstractmethod
    def set_email(self, user_id: str, email: str) -> User:
        """Give an account that has no email its verified one"""

    @abstractmethod
    def accept_policy(self, user_id: str, now: datetime) -> User | None:
        """Record that the person agreed to the policy of today"""

    @abstractmethod
    def update_profile(
        self, user_id: str, *, time_zone: str | None = None, **changes
    ) -> User | None:
        """Change these fields or return None for an unknown account"""


class InMemoryUserStore(UserStore):

    def __init__(self):
        self._lock = threading.RLock()
        self._by_id: dict[str, User] = {}
        self._identities: dict[tuple[str, str], tuple[str, str | None]] = {}

    def _find(self, **wanted) -> User | None:
        (field, value), = wanted.items()
        return next(
            (u for u in self._by_id.values() if getattr(u, field) == value),
            None,
        )

    def _change(self, user_id: str, **changes) -> User | None:
        user = self._by_id.get(user_id)
        if user is not None:
            user = self._by_id[user_id] = replace(user, **changes)
        return user

    def get_or_create_by_email(self, email, now):
        with self._lock:
            user = self._find(email=email)
            if user is not None:
                return user, False
            user = User(id=uuid.uuid4().hex, email=email, created_at=now)
            self._by_id[user.id] = user
            return user, True

    def get(self, user_id):
        with self._lock:
            return self._by_id.get(user_id)

    def find_by_username(self, username):
        with self._lock:
            return self._find(username=username)

    def find_by_identity(self, provider, subject):
        with self._lock:
            owner = self._identities.get((provider, subject))
            return self._by_id.get(owner[0]) if owner else None

    def link_identity(self, user_id, provider, subject, refresh_token):
        with self._lock:
            self._identities[provider, subject] = user_id, refresh_token

    def identity_tokens(self, user_id):
        with self._lock:
            return [
                token for owner, token in self._identities.values()
                if owner == user_id and token
            ]

    def set_email(self, user_id, email):
        with self._lock:
            if self._find(email=email) or self._by_id[user_id].email:
                raise email_taken()
            return self._change(user_id, email=email)

    def accept_policy(self, user_id, now):
        with self._lock:
            return self._change(user_id, accepted_policy=POLICY_VERSION)

    def update_profile(self, user_id, *, time_zone=None, **changes):
        with self._lock:
            name = changes.get("username")
            owner = self._find(username=name) if name else None
            if owner is not None and owner.id != user_id:
                raise username_taken()
            return self._change(user_id, **changes)
