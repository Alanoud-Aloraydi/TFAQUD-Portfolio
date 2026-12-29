from flask import Blueprint

from app.auth.decorators import current_account_id
from app.care.authz import CircleRole, READERS, require_circle_role
from app.core.database import transaction
from app.core.extensions import get_clock
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.measurements.inputs import PlanRequest, RevisePlanRequest
from app.measurements.plan_queries import MeasurementPlanQueries
from app.measurements.plans import MeasurementPlanService


bp = Blueprint(
    "measurements", __name__, url_prefix="/api/v1/circles/<circle_id>"
)


@bp.get("/measurement-plans")
@require_circle_role(*READERS)
def list_plans(circle_id):
    """Read the selected circle's plans"""
    with transaction() as session:
        values = MeasurementPlanQueries(session, get_clock().now()).plans(
            parse_uuid(circle_id)
        )
    return answer({"measurement_plans": values})


@bp.post("/measurement-plans")
@require_circle_role(CircleRole.MANAGER, area="measurements")
def create_plan(circle_id):
    """Add a scheduled measurement plan"""
    body = parse_json_body(PlanRequest)
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MeasurementPlanService(session, now).create(
            circle, current_account_id(), body
        )
        value = MeasurementPlanQueries(session, now).plan(circle, plan.id)
    return answer({"measurement_plan": value}, 201)


@bp.put("/measurement-plans/<plan_id>")
@require_circle_role(CircleRole.MANAGER, area="measurements")
def revise_plan(circle_id, plan_id):
    """Apply a plan revision from a future date"""
    body = parse_json_body(RevisePlanRequest)
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MeasurementPlanService(session, now).revise(
            circle, parse_uuid(plan_id), current_account_id(), body
        )
        value = MeasurementPlanQueries(session, now).plan(circle, plan.id)
    return answer({"measurement_plan": value})


@bp.post("/measurement-plans/<plan_id>/stop")
@require_circle_role(CircleRole.MANAGER, area="measurements")
def stop_plan(circle_id, plan_id):
    """Stop future tasks while retaining history"""
    circle, now = parse_uuid(circle_id), get_clock().now()
    with transaction() as session:
        plan = MeasurementPlanService(session, now).stop(
            circle, parse_uuid(plan_id), current_account_id()
        )
        value = MeasurementPlanQueries(session, now).plan(circle, plan.id)
    return answer({"measurement_plan": value})
