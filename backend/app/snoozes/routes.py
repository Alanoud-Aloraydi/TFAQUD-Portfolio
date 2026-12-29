from flask import Blueprint

from app.auth.decorators import current_account_id
from app.care.authz import RECORDERS, require_circle_role
from app.core.background import run_at
from app.core.database import transaction
from app.core.extensions import get_clock
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.push.due_snoozes import remind_due_now
from app.snoozes.inputs import SnoozeRequest
from app.snoozes.queries import saved_snooze
from app.snoozes.service import SnoozeService

bp = Blueprint(
    "snoozes",
    __name__,
    url_prefix="/api/v1/circles/<circle_id>",
)


@bp.put("/task-snoozes")
@require_circle_role(*RECORDERS)
def snooze_task(circle_id):
    body = parse_json_body(SnoozeRequest)
    now = get_clock().now()
    with transaction() as session:
        row = SnoozeService(session, now).snooze(
            parse_uuid(circle_id), current_account_id(), body
        )
        value = saved_snooze(session, row)
        remind_at = row.remind_at
    run_at(remind_at, now, remind_due_now)
    return answer({"snooze": value})
