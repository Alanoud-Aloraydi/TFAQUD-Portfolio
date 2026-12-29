from flask import Blueprint

from app.auth.decorators import current_account_id
from app.care.authz import CircleRole, READERS, require_circle_role
from app.core.database import transaction
from app.core.extensions import get_clock
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.medications.inputs import (
    CancelPendingRequest,
    PlanRequest,
    RevisePlanRequest,
)
from app.medications.plan_queries import MedicationPlanQueries
from app.medications.plan_revision import MedicationPlanRevision
from app.medications.plans import MedicationPlanService


bp = Blueprint(
    "medications",
    __name__,
    url_prefix="/api/v1/circles/<circle_id>",
)


@bp.get("/medication-plans")
@require_circle_role(*READERS)
def list_plans(circle_id):
    with transaction() as session:
        plans = MedicationPlanQueries(session, get_clock().now()).plans(
            parse_uuid(circle_id)
        )
    return answer({"medication_plans": plans})


@bp.post("/medication-plans")
@require_circle_role(CircleRole.MANAGER, area="medications")
def create_plan(circle_id):
    """Add a medicine (a manager only)"""
    body = parse_json_body(PlanRequest)
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MedicationPlanService(session, now).create(
            circle, current_account_id(), body
        )
        result = MedicationPlanQueries(session, now).plan(circle, plan.id)
    return answer({"medication_plan": result}, 201)


@bp.get("/medication-plans/<plan_id>")
@require_circle_role(*READERS)
def get_plan(circle_id, plan_id):
    """One medicine of the circle's patient"""
    with transaction() as session:
        plan = MedicationPlanQueries(session, get_clock().now()).plan(
            parse_uuid(circle_id), parse_uuid(plan_id)
        )
    return answer({"medication_plan": plan})


@bp.put("/medication-plans/<plan_id>")
@require_circle_role(CircleRole.MANAGER, area="medications")
def revise_plan(circle_id, plan_id):
    body = parse_json_body(RevisePlanRequest)
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MedicationPlanRevision(session, now).revise(
            circle, parse_uuid(plan_id), current_account_id(), body
        )
        result = MedicationPlanQueries(session, now).plan(circle, plan.id)
    return answer({"medication_plan": result})


@bp.post("/medication-plans/<plan_id>/stop")
@require_circle_role(CircleRole.MANAGER, area="medications")
def stop_plan(circle_id, plan_id):
    """Stop a medicine (a manager only); its history stays"""
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MedicationPlanService(session, now).stop(
            circle, parse_uuid(plan_id), current_account_id()
        )
        result = MedicationPlanQueries(session, now).plan(circle, plan.id)
    return answer({"medication_plan": result})


@bp.post("/medication-plans/<plan_id>/cancel-pending")
@require_circle_role(CircleRole.MANAGER, area="medications")
def cancel_pending_plan(circle_id, plan_id):
    """Cancel an edit that has not started yet (a manager only)"""
    body = parse_json_body(CancelPendingRequest)
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MedicationPlanService(session, now).cancel_pending(
            circle, parse_uuid(plan_id), body.expected_version_number
        )
        result = MedicationPlanQueries(session, now).plan(circle, plan.id)
    return answer({"medication_plan": result})
