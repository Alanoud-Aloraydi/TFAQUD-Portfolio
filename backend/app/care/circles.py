from datetime import date, datetime
from uuid import UUID

from sqlalchemy.orm import Session

from app.care.building import (
    CircleBuilder,
    own_basics,
    patient_names,
    zone_for,
)
from app.care.lookup import find_circle
from app.care.memberships import has_other_manager, remove_membership
from app.care.rules import CareRules
from app.core.errors import Forbidden, ValidationFailed
from app.models import CareCircle


class CircleService:
    """Creates renames leaves and deletes circles"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.rules = CareRules(session)
        self.builder = CircleBuilder(session, now)

    @property
    def superseded_requests(self) -> list[UUID]:
        """The requests the new circle closed"""
        return self.builder.superseded_requests

    def create_self(
        self,
        actor_id: UUID,
        name: str,
        birth_date: date | None,
        city: str | None,
        time_zone: str | None = None,
    ) -> CareCircle:
        """Create self-care with both patient identity and management"""
        account = self.rules.lock_accounts(actor_id)[actor_id]
        birth_date, city = own_basics(account, birth_date, city)
        self.rules.assign_app_mode(account, "detailed")
        self.rules.require_no_patient(actor_id)
        self.rules.require_room_for_circle(actor_id)
        return self.builder.create_circle(
            name,
            birth_date,
            city,
            {actor_id},
            patient_account=account,
            time_zone=time_zone,
        )

    def create_without_account(
        self,
        actor_id: UUID,
        first_name: str,
        last_name: str,
        birth_date: date,
        city: str,
        time_zone: str | None = None,
    ) -> CareCircle:
        """Create a care circle for a patient without an account"""
        account = self.rules.lock_accounts(actor_id)[actor_id]
        self.rules.assign_app_mode(account, "detailed")
        first_name, last_name = patient_names(first_name, last_name)
        self.rules.require_room_for_circle(actor_id)
        return self.builder.create_circle(
            None,
            birth_date,
            city,
            {actor_id},
            first_name=first_name,
            last_name=last_name,
            time_zone=time_zone,
        )

    def leave_circle(
        self, actor_id: UUID, circle_id: UUID, confirm_delete: bool = False
    ) -> None:
        self.rules.lock_accounts(actor_id)
        circle = self.rules.lock_circle(circle_id)
        self.rules.require_membership(actor_id, circle_id)
        is_patient = circle.account_id == actor_id
        others_stay = has_other_manager(self.session, actor_id, circle_id)
        if is_patient or not others_stay:
            if not confirm_delete:
                raise ValidationFailed(
                    "Explicit circle deletion is required.",
                    code="confirmation_required",
                )
            self.session.delete(circle)
        else:
            remove_membership(self.session, actor_id, circle_id)

    def rename_circle(
        self, actor_id: UUID, circle_id: UUID, name: str
    ) -> None:
        self.rules.lock_accounts(actor_id)
        circle = self.rules.lock_circle(circle_id)
        if circle.account_id is None:
            self.rules.require_manager(actor_id, circle_id)
        elif circle.account_id != actor_id:
            raise Forbidden(
                "Only the patient names this circle.",
                code="patient_names_circle",
            )
        if not name.strip():
            raise ValidationFailed(
                "The circle name cannot be blank.", code="invalid_circle_name"
            )
        circle.name = name.strip()

    def delete_circle(
        self, actor_id: UUID, circle_id: UUID, confirm: bool = False
    ) -> None:
        """Honor patient control or explicit last-manager departure"""
        self.rules.lock_accounts(actor_id)
        circle = self.rules.lock_circle(circle_id)
        if circle.account_id != actor_id:
            self.rules.require_manager(actor_id, circle_id)
            if has_other_manager(self.session, actor_id, circle_id):
                raise Forbidden("Only the patient controls this deletion.")
        if not confirm:
            raise ValidationFailed(
                "Explicit circle deletion is required.",
                code="confirmation_required",
            )
        self.session.delete(circle)

    def update_patient_profile(
        self,
        actor_id: UUID,
        circle_id: UUID,
        birth_date: date,
        city: str,
        first_name: str | None = None,
        last_name: str | None = None,
        time_zone: str | None = None,
    ) -> CareCircle:
        """Let managers and the linked patient edit basic medical identity"""
        circle = find_circle(self.session, circle_id)
        account_ids = {actor_id}
        if circle.account_id is not None:
            account_ids.add(circle.account_id)
        accounts = self.rules.lock_accounts(*account_ids)
        self.rules.require_complete_profile(accounts[actor_id])
        circle = self.rules.lock_circle(circle_id)
        if circle.account_id != actor_id:
            self.rules.require_manager(actor_id, circle_id)
        if circle.account_id is not None:
            if first_name is not None or last_name is not None:
                raise ValidationFailed(
                    "Linked patient names use the account.",
                    code="linked_patient_name",
                )
        else:
            circle.first_name, circle.last_name = patient_names(
                first_name, last_name
            )
        circle.time_zone = zone_for(time_zone, circle.time_zone)
        self.builder.check_patient_basics(circle, birth_date, city)
        holder = (
            accounts[circle.account_id]
            if circle.account_id is not None else circle
        )
        holder.birth_date = birth_date
        holder.city = city.strip()
        self.session.flush()
        return circle
