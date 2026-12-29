from flask import Blueprint

from app.care.authz import READERS, require_circle_role
from app.core.responses import answer
from app.core.validation import parse_uuid
from app.prayer_times.service import patient_place, prayer_times_for

bp = Blueprint("prayer_times", __name__, url_prefix="/api/v1/circles")


@bp.get("/<circle_id>/prayer-times")
@require_circle_role(*READERS)
def prayer_times(circle_id: str):
    """Return today's five prayer times in the patient's zone"""
    city, zone, day = patient_place(parse_uuid(circle_id))
    return answer({
        "date": day.isoformat(),
        "city": city,
        "timezone": zone,
        "timings": prayer_times_for(city, zone, day),
    })
