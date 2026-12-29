from datetime import datetime
from uuid import UUID

from sqlalchemy.orm import Session

from app.care.lookup import find_circle
from app.core.clock import patient_today
from app.core.errors import Conflict, ValidationFailed
from app.medications.inputs import PlanRequest
from app.medications.plan_lookup import (
    current_version,
    lock_plan,
    version_before,
)
from app.medications.plan_versions import (
    add_plan_version,
    normalize_medication_name,
    require_available_name,
)
from app.models import MedicationPlan


class MedicationPlanService:
    """Adds and stops medicines and cancels an edit that did not start"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def create(
        self,
        circle_id: UUID,
        actor_id: UUID,
        body: PlanRequest,
    ) -> MedicationPlan:
        patient = find_circle(self.session, circle_id, lock=True)
        if body.treatment_starts_on < patient_today(patient, self.now):
            raise ValidationFailed(code="medication_start_in_past")
        normalized_name = normalize_medication_name(body.name)
        require_available_name(
            self.session,
            patient,
            normalized_name,
            body,
            effective_from_on=body.treatment_starts_on,
        )
        plan = MedicationPlan(
            care_circle_id=patient.id,
            created_by_account_id=actor_id,
        )
        self.session.add(plan)
        self.session.flush()
        add_plan_version(
            self.session,
            plan,
            actor_id,
            body,
            1,
            normalized_name,
            body.treatment_starts_on,
        )
        return plan

    def cancel_pending(
        self,
        circle_id: UUID,
        plan_id: UUID,
        expected_version_number: int,
    ) -> MedicationPlan:
        """Cancel a future revision while retaining its audit version"""
        plan = lock_plan(self.session, circle_id, plan_id)
        if plan.stopped_at is not None:
            raise Conflict(code="medication_stopped")
        pending = current_version(self.session, plan.id)
        today = patient_today(
            find_circle(self.session, plan.care_circle_id), self.now
        )
        if (pending.version_number != expected_version_number
                or pending.effective_from_on <= today):
            raise Conflict(code="medication_version_conflict")
        previous = version_before(self.session, pending)
        if previous is None:
            raise Conflict(code="medication_version_conflict")
        pending.cancelled_at = self.now
        self.session.flush()
        previous.effective_until_on = None
        self.session.flush()
        return plan

    def stop(
        self,
        circle_id: UUID,
        plan_id: UUID,
        actor_id: UUID,
    ) -> MedicationPlan:
        plan = lock_plan(self.session, circle_id, plan_id)
        if plan.stopped_at is not None:
            return plan
        plan.stopped_at = self.now
        plan.stopped_by_account_id = actor_id
        self.session.flush()
        return plan
