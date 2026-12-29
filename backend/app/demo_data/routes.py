from flask import Blueprint, current_app

from app.core.database import require_database
from app.core.errors import NotFound
from app.core.extensions import get_clock
from app.core.internal_access import require_tick_secret
from app.core.responses import answer
from app.demo_data.command import demo_allowed, rebuild_demo

bp = Blueprint("demo", __name__, url_prefix="/internal")


@bp.post("/demo-data")
def refresh_demo():
    """Delete the demo accounts and make the demo story again now"""
    require_tick_secret()
    if not demo_allowed(current_app.config):
        raise NotFound()
    require_database()
    _, summary = rebuild_demo(get_clock().now(), reset=True)
    return answer({"circles": summary.circles, "medicines": summary.plans})
