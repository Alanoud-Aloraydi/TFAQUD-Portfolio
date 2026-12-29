from datetime import datetime
from uuid import UUID

from app.core.clock import is_zone, latest_today, require_old_enough
from app.core.errors import Conflict, NotFound, ValidationFailed
from app.legal.policy import POLICY_VERSION
from app.users.accounts import avatar_code_of, patient_circle_id
from app.users.inputs import ProfileRequest
from app.users.store import UserStore


class ProfileService:
    """Reads the signed-in account and saves its profile"""

    def __init__(self, users: UserStore, now: datetime):
        self.users = users
        self.now = now

    def account(self, user_id: str) -> dict:
        """The account as the account page needs it"""
        user = _existing(self.users.get(user_id))
        account_id = UUID(user.id)
        return {
            **user.to_dict(),
            "avatar_code": avatar_code_of(account_id),
            "patient_circle_id": patient_circle_id(account_id),
        }

    def save(self, user_id: str, body: ProfileRequest) -> dict:
        self._check(body)
        user = self.users.update_profile(
            user_id, time_zone=body.time_zone, **body.changes()
        )
        return _existing(user).to_dict()

    def accept_policy(self, user_id: str, version: str) -> dict:
        """Record the agreement to the policy the person has just read"""
        if version != POLICY_VERSION:
            raise Conflict(
                "The policy has changed. Read it again.",
                code="policy_changed",
            )
        user = self.users.accept_policy(user_id, self.now)
        return _existing(user).to_dict()

    def _check(self, body: ProfileRequest) -> None:
        if body.birth_date is not None:
            today = latest_today(self.now)
            if body.birth_date > today:
                raise ValidationFailed(
                    "The birth date cannot be in the future.",
                    code="invalid_birth_date",
                )
            require_old_enough(body.birth_date, today)
        if body.time_zone is not None and not is_zone(body.time_zone):
            raise ValidationFailed(
                "The time zone is not a known IANA zone.",
                code="invalid_time_zone",
            )


def _existing(user):
    if user is None:
        raise NotFound("This user does not exist.", code="user_not_found")
    return user
