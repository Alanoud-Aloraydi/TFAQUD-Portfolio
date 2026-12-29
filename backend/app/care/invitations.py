from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.addressing import addressed_to, find_person, is_for
from app.care.rules import CareRules
from app.core.errors import Forbidden, NotFound, ValidationFailed
from app.models import CareCircleInvitation, CareCircleManager


class InvitationService:
    """Sends invitations and records answers"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now
        self.rules = CareRules(session)

    def invite_manager(
        self, actor_id: UUID, circle_id: UUID, addressee: str
    ) -> CareCircleInvitation:
        """Create or resend a pending invitation under the circle lock"""
        person = find_person(self.session, addressee)
        self.rules.lock_accounts(actor_id)
        self.rules.lock_circle(circle_id)
        self.rules.require_manager(actor_id, circle_id)
        if person is not None and person.id == actor_id:
            raise ValidationFailed(
                "Self-invitations are not allowed.", code="self_invitation"
            )
        if person is not None and self.session.scalar(
            select(CareCircleManager.id).where(
                CareCircleManager.account_id == person.id,
                CareCircleManager.care_circle_id == circle_id,
            )
        ):
            raise ValidationFailed(
                "The account already manages this circle.",
                code="already_manager",
            )
        invitation = self.session.scalar(
            select(CareCircleInvitation).where(
                CareCircleInvitation.care_circle_id == circle_id,
                addressed_to(CareCircleInvitation, person)
                if person is not None
                else CareCircleInvitation.addressee == addressee,
                CareCircleInvitation.status == "pending",
            )
        )
        if invitation:
            invitation.last_sent_at = self.now
        else:
            invitation = CareCircleInvitation(
                care_circle_id=circle_id,
                invited_by_account_id=actor_id,
                addressee=addressee,
                addressee_account_id=person.id if person else None,
                last_sent_at=self.now,
            )
            self.session.add(invitation)
        self.session.flush()
        return invitation

    def respond_invitation(
        self, actor_id: UUID, invitation_id: UUID, accept: bool
    ) -> CareCircleInvitation:
        """Accept or decline only an invitation to the actor"""
        account = self.rules.lock_accounts(actor_id)[actor_id]
        self.rules.require_complete_profile(account)
        invitation = self.rules.get_invitation(invitation_id)
        self.rules.lock_circle(invitation.care_circle_id)
        invitation = self.rules.get_invitation(invitation_id, lock=True)
        if not is_for(invitation, account):
            raise Forbidden("This invitation targets another account.")
        desired = "accepted" if accept else "declined"
        if invitation.status == desired:
            return invitation
        if invitation.status != "pending":
            raise ValidationFailed(
                "The invitation is no longer pending.",
                code="invitation_not_pending",
            )
        if accept:
            self.rules.require_room_for_circle(actor_id)
            self.rules.assign_app_mode(account, "detailed")
            self.session.add(
                CareCircleManager(
                    account_id=actor_id,
                    care_circle_id=invitation.care_circle_id,
                )
            )
        invitation.status = desired
        invitation.responded_by_account_id = actor_id
        invitation.responded_at = self.now
        self.session.flush()
        return invitation

    def cancel_invitation(
        self,
        actor_id: UUID,
        invitation_id: UUID,
        circle_id: UUID | None = None,
    ) -> None:
        """Let any current manager cancel a still-pending invitation"""
        self.rules.lock_accounts(actor_id)
        invitation = self.rules.get_invitation(invitation_id)
        self._check_invitation_circle(invitation, circle_id)
        self.rules.lock_circle(invitation.care_circle_id)
        self.rules.require_manager(actor_id, invitation.care_circle_id)
        invitation = self.rules.get_invitation(invitation_id, lock=True)
        if invitation.status == "cancelled":
            return
        if invitation.status != "pending":
            raise ValidationFailed(
                "Only pending invitations can be canceled.",
                code="invitation_not_cancelable",
            )
        invitation.status = "cancelled"

    def resend_invitation(
        self, actor_id: UUID, circle_id: UUID, invitation_id: UUID
    ) -> CareCircleInvitation:
        """Mark a pending invitation as sent again from its own circle"""
        self.rules.lock_accounts(actor_id)
        self.rules.lock_circle(circle_id)
        self.rules.require_manager(actor_id, circle_id)
        invitation = self.rules.get_invitation(invitation_id, lock=True)
        self._check_invitation_circle(invitation, circle_id)
        if invitation.status != "pending":
            raise ValidationFailed(
                "Only pending invitations can be sent again.",
                code="invitation_not_pending",
            )
        invitation.last_sent_at = self.now
        self.session.flush()
        return invitation

    @staticmethod
    def _check_invitation_circle(
        invitation: CareCircleInvitation, circle_id: UUID | None
    ) -> None:
        if circle_id is not None and invitation.care_circle_id != circle_id:
            raise NotFound("The invitation does not exist.")
