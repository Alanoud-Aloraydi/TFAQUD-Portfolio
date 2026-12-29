from uuid import UUID

from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session

from app.care.leader import leader_id
from app.care.lookup import find_circle
from app.core.errors import Forbidden, NotFound, ValidationFailed
from app.models import (
    Account,
    CareCircle,
    CareCircleInvitation,
    CareCircleManager,
    CareCircleRequest,
)


MAX_CIRCLES = 6


class CareRules:
    """Locks what a change needs and refuses who may not make it"""

    def __init__(self, session: Session):
        self.session = session

    def require_complete_profile(self, account: Account) -> None:
        if (
            not account.first_name
            or not account.last_name
            or not account.display_name
        ):
            raise ValidationFailed(
                "Complete the account profile first.",
                code="profile_incomplete",
            )

    def assign_app_mode(self, account: Account, mode: str) -> None:
        self.require_complete_profile(account)
        if mode not in {"detailed", "simplified"}:
            raise ValidationFailed(
                "Unknown account mode.", code="invalid_mode"
            )
        if account.app_mode not in {None, mode}:
            raise ValidationFailed(
                "The account mode cannot change.", code="mode_conflict"
            )
        account.app_mode = mode
        self.session.flush()

    def require_no_patient(self, account_id: UUID) -> None:
        circle_id = self.session.scalar(
            select(CareCircle.id).where(CareCircle.account_id == account_id)
        )
        if circle_id is not None:
            raise ValidationFailed(
                "This account already has a care circle.",
                code="already_has_circle",
            )

    def require_manager(self, actor_id: UUID, circle_id: UUID) -> None:
        membership = self.session.scalar(
            select(CareCircleManager).where(
                CareCircleManager.account_id == actor_id,
                CareCircleManager.care_circle_id == circle_id,
            )
        )
        if membership is None or not (
            membership.can_edit_any or self._leads(actor_id, circle_id)
        ):
            raise Forbidden("A current manager membership is required.")

    def _leads(self, actor_id: UUID, circle_id: UUID) -> bool:
        circle = self.session.get(CareCircle, circle_id)
        return circle is not None and leader_id(self.session, circle) == (
            actor_id
        )

    def require_leader(self, actor_id: UUID, circle: CareCircle) -> None:
        if leader_id(self.session, circle) != actor_id:
            raise Forbidden("Only the circle's leader manages its members.")

    def require_membership(self, actor_id: UUID, circle_id: UUID) -> None:
        member_id = self.session.scalar(
            select(CareCircleManager.id).where(
                CareCircleManager.account_id == actor_id,
                CareCircleManager.care_circle_id == circle_id,
            )
        )
        if member_id is None:
            raise Forbidden("A circle membership is required.")

    def lock_accounts(self, *account_ids: UUID) -> dict[UUID, Account]:
        accounts = self.session.scalars(
            select(Account)
            .where(Account.id.in_(set(account_ids)))
            .order_by(Account.id)
            .with_for_update()
            .execution_options(populate_existing=True)
        ).all()
        if len(accounts) != len(set(account_ids)):
            raise NotFound("An account does not exist.")
        return {account.id: account for account in accounts}

    def lock_circle(self, circle_id: UUID) -> CareCircle:
        return find_circle(self.session, circle_id, lock=True)

    def open_for(
        self, actor_id: UUID, circle_id: UUID, *, lock: bool
    ) -> CareCircle:
        """Open the circle for its patient or a manager only"""
        self.lock_accounts(actor_id)
        circle = find_circle(self.session, circle_id, lock=lock)
        if circle.account_id != actor_id:
            self.require_manager(actor_id, circle_id)
        return circle

    def get_creation_request(
        self, request_id: UUID, *, lock: bool = False
    ) -> CareCircleRequest:
        request = self.session.get(
            CareCircleRequest,
            request_id,
            with_for_update=lock,
            populate_existing=True,
        )
        if request is None:
            raise NotFound("The circle request does not exist.")
        return request

    def get_invitation(
        self, invitation_id: UUID, *, lock: bool = False
    ) -> CareCircleInvitation:
        invitation = self.session.get(
            CareCircleInvitation,
            invitation_id,
            with_for_update=lock,
            populate_existing=True,
        )
        if invitation is None:
            raise NotFound("The invitation does not exist.")
        return invitation

    def require_room_for_circle(self, account_id: UUID) -> None:
        circles = set(
            self.session.scalars(
                select(CareCircleManager.care_circle_id).where(
                    CareCircleManager.account_id == account_id
                )
            )
        )
        circles.update(
            self.session.scalars(
                select(CareCircle.id).where(
                    CareCircle.account_id == account_id
                )
            )
        )
        waiting = self.session.scalar(
            select(func.count()).select_from(CareCircleRequest).where(
                or_(
                    and_(
                        CareCircleRequest.requested_by_account_id
                        == account_id,
                        CareCircleRequest.status.in_(["pending", "accepted"]),
                    ),
                    and_(
                        CareCircleRequest.responded_by_account_id
                        == account_id,
                        CareCircleRequest.status == "accepted",
                    ),
                )
            )
        )
        if len(circles) + (waiting or 0) >= MAX_CIRCLES:
            raise ValidationFailed(
                f"A person can be in at most {MAX_CIRCLES} circles.",
                code="too_many_circles",
            )
