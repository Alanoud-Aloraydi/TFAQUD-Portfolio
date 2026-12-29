from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.users.accounts import recorder_response
from app.medical.parts import MedicalProfile
from app.models import Account, CareCircle, CareCircleManager, EmergencyContact


def contact_views(
    session: Session, contacts: list[EmergencyContact]
) -> list[dict]:
    """Emergency contacts as the app reads them"""
    circles = {contact.care_circle_id for contact in contacts}
    members = select(CareCircleManager.account_id).where(
        CareCircleManager.care_circle_id.in_(circles)
    )
    patients = select(CareCircle.account_id).where(CareCircle.id.in_(circles))
    # Only people of the circle: nobody checked whose number this is
    accounts = {
        account.phone_number: account
        for account in session.scalars(
            select(Account).where(
                Account.phone_number.in_(
                    {contact.phone_number for contact in contacts}
                ),
                or_(Account.id.in_(members), Account.id.in_(patients)),
            )
        )
    }
    return [
        one_contact_view(contact, accounts.get(contact.phone_number))
        for contact in contacts
    ]


def contact_view(session: Session, contact: EmergencyContact) -> dict:
    """One emergency contact as `contact_views` reads it"""
    return contact_views(session, [contact])[0]


def one_contact_view(
    contact: EmergencyContact, account: Account | None
) -> dict:
    return {
        "id": str(contact.id),
        "name": contact.name,
        "relation": contact.relation,
        "relation_other": contact.relation_other,
        "phone_number": contact.phone_number,
        "verified": account is not None,
        "account": recorder_response(account),
    }


def medical_view(profile: MedicalProfile) -> dict:
    """The medical profile as the app reads it"""
    return {
        "blood_type": profile.blood_type,
        "conditions": profile.conditions,
        "allergies": profile.allergies,
    }


def emergency_card_view(
    session: Session,
    patient: CareCircle,
    profile: MedicalProfile,
    contacts: list[EmergencyContact],
) -> dict:
    """The emergency card: only what a helper needs to read quickly"""
    linked = (
        session.get(Account, patient.account_id)
        if patient.account_id
        else None
    )
    source = linked if linked else patient
    return {
        "first_name": source.first_name,
        "last_name": source.last_name,
        **medical_view(profile),
        "emergency_contacts": contact_views(session, contacts),
    }
