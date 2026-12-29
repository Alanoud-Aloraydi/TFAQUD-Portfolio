from uuid import UUID

from flask import Blueprint

from app.auth.decorators import current_auth, require_auth
from app.core import metrics
from app.core.database import require_database, transaction
from app.core.extensions import get_clock, server_reminders_on
from app.core.internal_access import require_tick_secret
from app.core.responses import answer
from app.core.validation import parse_json_body
from app.push.inputs import PushSubscriptionInput
from app.push.scheduled import run_tick
from app.push.subscriptions import keep_subscription


bp = Blueprint("push", __name__, url_prefix="/api/v1/accounts/me")

tick_bp = Blueprint("tick", __name__, url_prefix="/internal")


@bp.put("/push-subscription")
@require_auth
def keep_push_subscription():
    body = parse_json_body(PushSubscriptionInput)
    require_database()
    granted = body.server_reminders and server_reminders_on()
    with transaction() as session:
        keep_subscription(
            session,
            UUID(current_auth().session_id),
            body.subscription_id,
            granted,
        )
    return answer({"server_reminders": granted})


@tick_bp.post("/tick")
def tick():
    require_tick_secret()
    require_database()
    run_tick(get_clock().now())
    return "", 204


@tick_bp.get("/metrics")
def read_metrics():
    """This process's counters since it started (`metricssnapshot`)"""
    require_tick_secret()
    return answer(metrics.snapshot())
