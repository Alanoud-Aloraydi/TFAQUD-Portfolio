from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.care.addressing import addressed_to
from app.care.memberships import has_other_manager, remove_membership
from app.care.rules import CareRules
from app.core.errors import ValidationFailed
from app.models import (
    Account,
    CareCircle,
    CareCircleInvitation,
    CareCircleManager,
    CareCircleRequest,
    OtpRequest,
)


class AccountDeletion:
    """Deletes an account after settling each of its circles"""

    def __init__(self, session: Session):
        self.session = session
        self.rules = CareRules(session)

    def delete_account(
        self,
        actor_id: UUID,
        patient_choice: str | None = None,
        delete_last_managed_circles: bool = False,
    ) -> None:
        """Resolve patient ownership and every membership before deletion"""
        account = self.rules.lock_accounts(actor_id)[actor_id]
        own = self.session.scalar(
            select(CareCircle).where(CareCircle.account_id == actor_id)
        )
        circle_ids = set(
            self.session.scalars(
                select(CareCircleManager.care_circle_id).where(
                    CareCircleManager.account_id == actor_id
                )
            )
        )
        if own:
            circle_ids.add(own.id)
            if patient_choice not in {"delete", "continue"}:
                raise ValidationFailed(
                    "Choose deletion or continued care.",
                    code="patient_choice_required",
                )
        for circle_id in sorted(circle_ids):
            self._resolve_account_circle(
                account,
                own,
                circle_id,
                patient_choice,
                delete_last_managed_circles,
            )
        self._forget(account)
        self.session.delete(account)
        self.session.flush()

    def _forget(self, account: Account) -> None:
        self.session.execute(
            delete(CareCircleRequest).where(
                addressed_to(CareCircleRequest, account),
                CareCircleRequest.status.in_(["pending", "accepted"]),
            )
        )
        self.session.execute(
            delete(CareCircleInvitation).where(
                addressed_to(CareCircleInvitation, account),
                CareCircleInvitation.status == "pending",
            )
        )
        self.session.execute(
            delete(OtpRequest).where(OtpRequest.email == account.email)
        )

    def _resolve_account_circle(
        self,
        account: Account,
        own: CareCircle | None,
        circle_id: UUID,
        patient_choice: str | None,
        delete_last_managed_circles: bool,
    ) -> None:
        circle = self.rules.lock_circle(circle_id)
        own_circle = own is not None and own.id == circle_id
        if own_circle and patient_choice == "delete":
            self.session.delete(circle)
            self.session.flush()
            return
        if not has_other_manager(self.session, account.id, circle_id):
            if own_circle or not delete_last_managed_circles:
                raise ValidationFailed(
                    "Another manager must remain.", code="last_manager"
                )
            self.session.delete(circle)
            self.session.flush()
            return
        if own_circle:
            circle.first_name = account.first_name
            circle.last_name = account.last_name
            circle.birth_date = account.birth_date
            circle.city = account.city
            circle.avatar_code = account.avatar_code
            circle.name = None
            circle.account_id = None
            self.session.flush()
        remove_membership(self.session, account.id, circle_id)
