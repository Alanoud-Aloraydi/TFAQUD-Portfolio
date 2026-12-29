from flask import Blueprint

from app.auth.decorators import require_auth
from app.care.work import care_work
from app.circles.previous import previous_notifications_view
from app.core.responses import answer

bp = Blueprint(
    "previous_notifications", __name__, url_prefix="/api/v1/notifications"
)


@bp.get("/previous")
@require_auth
def previous():
    with care_work() as work:
        items = previous_notifications_view(
            work.session, work.account, work.now
        )
    return answer({"previous": items})
