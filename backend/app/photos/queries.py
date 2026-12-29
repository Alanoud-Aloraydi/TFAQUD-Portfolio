from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.authz import CircleRole
from app.care.lookup import find_circle
from app.core.errors import NotFound
from app.models import CareCircle, CareCircleManager, MedicationPlan


def patient_portrait(session: Session, circle_id: UUID) -> tuple[str, UUID]:
    """Whose image shows the patient: the account's or the circle's"""
    return _portrait(find_circle(session, circle_id))


def writable_portrait(
    session: Session, circle_id: UUID, viewer: UUID, role: CircleRole
) -> tuple[str, UUID]:
    """The patient's image for the patient or the manager who may set it"""
    patient = find_circle(session, circle_id)
    is_patient = patient.account_id == viewer
    manages_it = role == CircleRole.MANAGER and patient.account_id is None
    if not is_patient and not manages_it:
        raise NotFound()
    return _portrait(patient)


def _portrait(patient: CareCircle) -> tuple[str, UUID]:
    if patient.account_id is not None:
        return "account", patient.account_id
    return "patient", patient.id


def member_portrait(
    session: Session, circle_id: UUID, account_id: UUID
) -> tuple[str, UUID]:
    """The image of a member or the patient of this circle only"""
    member = session.scalar(select(CareCircleManager.id).where(
        CareCircleManager.care_circle_id == circle_id,
        CareCircleManager.account_id == account_id,
    ))
    patient = find_circle(session, circle_id)
    if member is None and patient.account_id != account_id:
        raise NotFound()
    return "account", account_id


def medicine_image(
    session: Session, circle_id: UUID, plan_id: UUID
) -> tuple[str, UUID]:
    """The image of the circle's medicine; 404 for another circle's"""
    plan = session.scalar(select(MedicationPlan.id).where(
        MedicationPlan.id == plan_id,
        MedicationPlan.care_circle_id == circle_id,
    ))
    if plan is None:
        raise NotFound()
    return "medication", plan
