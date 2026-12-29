from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.errors import Conflict, NotFound
from app.models import MedicationPlan, MedicationPlanVersion


def lock_plan(
    session: Session, circle_id: UUID, plan_id: UUID
) -> MedicationPlan:
    """Lock the circle then its medicine before a change"""
    circle = find_circle(session, circle_id, lock=True)
    plan = session.scalar(
        select(MedicationPlan)
        .where(
            MedicationPlan.id == plan_id,
            MedicationPlan.care_circle_id == circle.id,
        )
        .with_for_update()
    )
    if plan is None:
        raise NotFound("The medication plan does not exist.")
    return plan


def current_version(session: Session, plan_id: UUID) -> MedicationPlanVersion:
    version = session.scalar(
        select(MedicationPlanVersion).where(
            MedicationPlanVersion.medication_plan_id == plan_id,
            MedicationPlanVersion.effective_until_on.is_(None),
            MedicationPlanVersion.cancelled_at.is_(None),
        )
    )
    if version is None:
        raise Conflict(code="medication_has_no_current_version")
    return version


def version_before(
    session: Session, version: MedicationPlanVersion
) -> MedicationPlanVersion | None:
    """The version that ends on the day this one starts"""
    return session.scalar(
        select(MedicationPlanVersion).where(
            MedicationPlanVersion.medication_plan_id
            == version.medication_plan_id,
            MedicationPlanVersion.effective_until_on
            == version.effective_from_on,
            MedicationPlanVersion.cancelled_at.is_(None),
        )
    )


def next_version_number(session: Session, plan_id: UUID) -> int:
    latest = session.scalar(
        select(func.max(MedicationPlanVersion.version_number)).where(
            MedicationPlanVersion.medication_plan_id == plan_id
        )
    )
    return latest + 1
