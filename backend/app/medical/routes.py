from flask import Blueprint

from app.care.authz import READERS, RECORDERS, require_circle_role
from app.care.views import patient_view
from app.care.work import care_work
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.medical.contacts import EmergencyContactService
from app.medical.inputs import EmergencyContactInput, MedicalProfileInput
from app.medical.profile import MedicalProfileService
from app.medical.views import (
    contact_view,
    contact_views,
    emergency_card_view,
    medical_view,
)

bp = Blueprint("circle_medical", __name__, url_prefix="/api/v1/circles")


@bp.get("/<circle_id>/medical-profile")
@require_circle_role(*READERS)
def get_medical_profile(circle_id):
    """The whole medical file page: patient health data contacts"""
    with care_work() as work:
        profiles = MedicalProfileService(work.session)
        patient, profile, contacts = profiles.get_file(
            work.actor, parse_uuid(circle_id, "care circle")
        )
        view = {
            "patient": patient_view(work.session, patient, work.actor),
            "medical_profile": medical_view(profile),
            "emergency_contacts": contact_views(work.session, contacts),
        }
    return answer(view)


@bp.get("/<circle_id>/emergency-card")
@require_circle_role(*READERS)
def get_emergency_card(circle_id):
    """The read-only emergency card (F18)"""
    with care_work() as work:
        profiles = MedicalProfileService(work.session)
        patient, profile, contacts = profiles.get_file(
            work.actor, parse_uuid(circle_id, "care circle")
        )
        card = emergency_card_view(
            work.session, patient, profile, contacts
        )
    return answer({"emergency_card": card})


@bp.patch("/<circle_id>/medical-profile")
@require_circle_role(*RECORDERS)
def update_medical_profile(circle_id):
    """Change only the parts that are in the body; null clears a part"""
    body = parse_json_body(MedicalProfileInput)
    with care_work() as work:
        profile = MedicalProfileService(work.session).update_profile(
            work.actor, parse_uuid(circle_id, "care circle"), body.to_update()
        )
        view = medical_view(profile)
    return answer({"medical_profile": view})


@bp.post("/<circle_id>/emergency-contacts")
@require_circle_role(*RECORDERS)
def add_emergency_contact(circle_id):
    """Add an emergency contact to the patient's card"""
    body = parse_json_body(EmergencyContactInput)
    with care_work() as work:
        contact = EmergencyContactService(work.session).add_contact(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            body.name,
            body.relation,
            body.relation_other,
            body.phone_number,
        )
        view = contact_view(work.session, contact)
    return answer({"emergency_contact": view}, 201)


@bp.put("/<circle_id>/emergency-contacts/<contact_id>")
@require_circle_role(*RECORDERS)
def update_emergency_contact(circle_id, contact_id):
    """Change one emergency contact"""
    body = parse_json_body(EmergencyContactInput)
    with care_work() as work:
        contact = EmergencyContactService(work.session).update_contact(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            parse_uuid(contact_id, "emergency contact"),
            body.name,
            body.relation,
            body.relation_other,
            body.phone_number,
        )
        view = contact_view(work.session, contact)
    return answer({"emergency_contact": view})


@bp.delete("/<circle_id>/emergency-contacts/<contact_id>")
@require_circle_role(*RECORDERS)
def delete_emergency_contact(circle_id, contact_id):
    """Remove one emergency contact"""
    with care_work() as work:
        EmergencyContactService(work.session).delete_contact(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            parse_uuid(contact_id, "emergency contact"),
        )
    return "", 204
