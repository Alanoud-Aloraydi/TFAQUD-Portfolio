from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.rules import CareRules
from app.core.errors import NotFound, ValidationFailed
from app.medical.parts import MAX_EMERGENCY_CONTACTS, check_other, invalid
from app.models import CareCircle, EmergencyContact
from app.models.medical import CONTACT_RELATIONS


def emergency_contacts(
    session: Session, circle_id: UUID
) -> list[EmergencyContact]:
    """The contacts of the circle in the order they were added"""
    return list(
        session.scalars(
            select(EmergencyContact)
            .where(EmergencyContact.care_circle_id == circle_id)
            .order_by(EmergencyContact.created_at, EmergencyContact.id)
        )
    )


class EmergencyContactService:
    """Adds changes and removes the contacts of a patient"""

    def __init__(self, session: Session):
        self.session = session
        self.rules = CareRules(session)

    def add_contact(
        self,
        actor_id: UUID,
        circle_id: UUID,
        name: str,
        relation: str,
        relation_other: str | None,
        phone: str,
    ) -> EmergencyContact:
        """Add a contact"""
        name, relation_other = self._check_contact(
            name, relation, relation_other
        )
        patient = self.rules.open_for(actor_id, circle_id, lock=True)
        contacts = emergency_contacts(self.session, patient.id)
        if len(contacts) >= MAX_EMERGENCY_CONTACTS:
            raise ValidationFailed(
                f"A patient can have at most {MAX_EMERGENCY_CONTACTS} "
                "emergency contacts.",
                code="too_many_contacts",
            )
        if any(contact.phone_number == phone for contact in contacts):
            raise ValidationFailed(
                "This phone number is already an emergency contact.",
                code="duplicate_contact",
            )
        contact = EmergencyContact(
            care_circle_id=patient.id,
            name=name,
            relation=relation,
            relation_other=relation_other,
            phone_number=phone,
        )
        self.session.add(contact)
        self.session.flush()
        self.session.refresh(contact)
        return contact

    def update_contact(
        self,
        actor_id: UUID,
        circle_id: UUID,
        contact_id: UUID,
        name: str,
        relation: str,
        relation_other: str | None,
        phone: str,
    ) -> EmergencyContact:
        """Replace name relation and phone of one contact"""
        name, relation_other = self._check_contact(
            name, relation, relation_other
        )
        patient = self.rules.open_for(actor_id, circle_id, lock=True)
        contact = self._get_contact(patient, contact_id)
        if any(
            other.phone_number == phone and other.id != contact.id
            for other in emergency_contacts(self.session, patient.id)
        ):
            raise ValidationFailed(
                "This phone number is already an emergency contact.",
                code="duplicate_contact",
            )
        contact.name = name
        contact.relation = relation
        contact.relation_other = relation_other
        contact.phone_number = phone
        self.session.flush()
        return contact

    def delete_contact(
        self, actor_id: UUID, circle_id: UUID, contact_id: UUID
    ) -> None:
        """Remove one contact of this circle's patient"""
        patient = self.rules.open_for(actor_id, circle_id, lock=True)
        self.session.delete(self._get_contact(patient, contact_id))
        self.session.flush()

    def _get_contact(
        self, patient: CareCircle, contact_id: UUID
    ) -> EmergencyContact:
        contact = self.session.get(
            EmergencyContact,
            contact_id,
            with_for_update=True,
            populate_existing=True,
        )
        if contact is None or contact.care_circle_id != patient.id:
            raise NotFound("The emergency contact does not exist.")
        return contact

    @staticmethod
    def _check_contact(
        name: str, relation: str, relation_other: str | None
    ) -> tuple[str, str | None]:
        name = name.strip()
        if not name or len(name) > 50:
            raise invalid(
                "name", "invalid_name", "The name must be 1 to 50 characters."
            )
        if relation not in CONTACT_RELATIONS:
            raise invalid("relation", "unknown_choice", "Unknown relation.")
        return name, check_other("relation_other", [relation], relation_other)
