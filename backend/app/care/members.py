from uuid import UUID

from sqlalchemy.orm import Session

from app.care.leader import AREAS, patient_leads
from app.care.memberships import lock_membership, remove_membership
from app.care.rules import CareRules
from app.core.errors import Conflict, NotFound, ValidationFailed


class MemberService:
    """Lets the leader manage the members"""

    def __init__(self, session: Session):
        self.session = session
        self.rules = CareRules(session)

    def update_member_access(
        self,
        actor_id: UUID,
        circle_id: UUID,
        member_id: UUID,
        areas: dict[str, bool],
    ) -> None:
        self.rules.lock_accounts(actor_id, member_id)
        circle = self.rules.lock_circle(circle_id)
        self.rules.require_leader(actor_id, circle)
        if member_id == actor_id:
            raise ValidationFailed(
                "The leader always edits everything.", code="circle_owner"
            )
        membership = lock_membership(self.session, member_id, circle_id)
        for area, allowed in areas.items():
            if area not in AREAS:
                raise ValidationFailed(
                    "Unknown area.", code="validation_error"
                )
            setattr(membership, f"can_edit_{area}", allowed)
        self.session.flush()

    def hand_over_leadership(
        self, actor_id: UUID, circle_id: UUID, member_id: UUID
    ) -> None:
        """Let the leader hand the circle to another member"""
        self.rules.lock_accounts(actor_id, member_id)
        circle = self.rules.lock_circle(circle_id)
        self.rules.require_leader(actor_id, circle)
        if patient_leads(self.session, circle):
            raise Conflict(
                "The patient leads their own circle.", code="patient_leads"
            )
        if member_id == actor_id:
            return
        lock_membership(self.session, member_id, circle_id)
        circle.leader_account_id = member_id
        self.session.flush()

    def remove_member(
        self, actor_id: UUID, circle_id: UUID, member_id: UUID
    ) -> None:
        self.rules.lock_accounts(actor_id, member_id)
        circle = self.rules.lock_circle(circle_id)
        self.rules.require_leader(actor_id, circle)
        if member_id == actor_id or member_id == circle.account_id:
            raise ValidationFailed(
                "The circle owner cannot be removed.", code="circle_owner"
            )
        if not remove_membership(self.session, member_id, circle_id):
            raise NotFound("The circle member does not exist.")
