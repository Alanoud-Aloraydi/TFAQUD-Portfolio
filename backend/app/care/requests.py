from datetime import date, datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.addressing import addressed_to, find_person, is_for
from app.care.building import CircleBuilder, own_basics
from app.care.rules import CareRules
from app.care.naming import OWN_NAME_DEFAULT
from app.core.errors import Forbidden, NotFound, ValidationFailed
from app.models import CareCircle, CareCircleRequest


class CircleRequestService:
    """Sends answers and completes circle requests"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now
        self.rules = CareRules(session)
        self.builder = CircleBuilder(session, now)

    @property
    def superseded_requests(self) -> list[UUID]:
        """The other requests the new circle closed"""
        return self.builder.superseded_requests

    def request_creation(
        self, actor_id: UUID, addressee: str, mode: str
    ) -> CareCircleRequest:
        person = find_person(self.session, addressee)
        account_ids = [actor_id] + ([person.id] if person else [])
        account = self.rules.lock_accounts(*account_ids)[actor_id]
        self.rules.require_complete_profile(account)
        if person is not None and person.id == actor_id:
            raise ValidationFailed(
                "You cannot request a circle for yourself.",
                code="self_request",
            )
        if mode not in {"detailed", "simplified"}:
            raise ValidationFailed(
                "The proposed mode is not valid.", code="invalid_mode"
            )
        if person:
            self.rules.require_no_patient(person.id)
        existing = self.session.scalar(
            select(CareCircleRequest).where(
                CareCircleRequest.requested_by_account_id == actor_id,
                addressed_to(CareCircleRequest, person)
                if person is not None
                else CareCircleRequest.addressee == addressee,
                CareCircleRequest.status.in_(["pending", "accepted"]),
            )
        )
        if existing:
            return existing
        self.rules.require_room_for_circle(actor_id)
        request = CareCircleRequest(
            requested_by_account_id=actor_id,
            addressee=addressee,
            addressee_account_id=person.id if person else None,
            proposed_app_mode=mode,
        )
        self.session.add(request)
        self.session.flush()
        return request

    def cancel_creation(self, actor_id: UUID, request_id: UUID) -> None:
        """Allow the requester or verified patient to cancel pending care"""
        account = self.rules.lock_accounts(actor_id)[actor_id]
        request = self.rules.get_creation_request(request_id, lock=True)
        if (
            request.requested_by_account_id != actor_id
            and not is_for(request, account)
        ):
            raise Forbidden("This request belongs to another account.")
        if request.status == "cancelled":
            return
        if request.status not in {"pending", "accepted"}:
            raise ValidationFailed(
                "Only incomplete requests can be canceled.",
                code="request_not_cancelable",
            )
        request.status = "cancelled"

    def respond_creation(
        self, actor_id: UUID, request_id: UUID, accept: bool
    ) -> CareCircleRequest:
        """Record verified patient consent without creating a circle"""
        account = self.rules.lock_accounts(actor_id)[actor_id]
        self.rules.require_complete_profile(account)
        request = self.rules.get_creation_request(request_id, lock=True)
        if not is_for(request, account):
            raise Forbidden("This request targets another account.")
        desired = "accepted" if accept else "declined"
        if request.status == desired:
            return request
        if request.status != "pending":
            raise ValidationFailed(
                "The request is no longer pending.",
                code="request_not_pending",
            )
        if accept:
            self.rules.require_no_patient(actor_id)
            other = self.session.scalar(
                select(CareCircleRequest.id).where(
                    CareCircleRequest.responded_by_account_id == actor_id,
                    CareCircleRequest.status == "accepted",
                )
            )
            if other:
                raise ValidationFailed(
                    "Complete or cancel accepted care.",
                    code="accepted_request_exists",
                )
            self.rules.require_room_for_circle(actor_id)
        request.status = desired
        request.responded_by_account_id = actor_id
        request.responded_at = self.now
        self.session.flush()
        return request

    def complete_creation(
        self,
        actor_id: UUID,
        request_id: UUID,
        birth_date: date | None,
        city: str | None,
        *,
        name: str | None = None,
        time_zone: str | None = None,
    ) -> CareCircle:
        """Activate only the accepted request owned by this patient"""
        request = self.rules.get_creation_request(request_id)
        accounts = self.rules.lock_accounts(
            actor_id, request.requested_by_account_id
        )
        request = self.rules.get_creation_request(request_id, lock=True)
        account = accounts[actor_id]
        if not is_for(request, account):
            raise Forbidden("This request targets another account.")
        if request.status == "completed":
            circle = self.session.get(CareCircle, request.care_circle_id)
            if circle is None:
                raise NotFound("The care circle does not exist.")
            return circle
        if (
            request.status != "accepted"
            or request.responded_by_account_id != actor_id
        ):
            raise ValidationFailed(
                "Patient consent is required.", code="consent_required"
            )
        self.rules.require_no_patient(actor_id)
        birth_date, city = own_basics(account, birth_date, city)
        self.rules.assign_app_mode(account, request.proposed_app_mode)
        requester = accounts[request.requested_by_account_id]
        self.rules.assign_app_mode(requester, "detailed")
        managers = {request.requested_by_account_id}
        if account.app_mode == "detailed":
            managers.add(actor_id)
        own_name = (name or "").strip() or OWN_NAME_DEFAULT
        circle = self.builder.create_circle(
            own_name,
            birth_date,
            city,
            managers,
            patient_account=account,
            leader=request.requested_by_account_id,
            time_zone=time_zone,
            completing=request.id,
        )
        request.status = "completed"
        request.care_circle_id = circle.id
        request.completed_at = self.now
        self.session.flush()
        return circle
