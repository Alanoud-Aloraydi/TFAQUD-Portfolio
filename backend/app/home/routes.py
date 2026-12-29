from flask import Blueprint

from app.auth.decorators import current_auth, require_auth
from app.core.extensions import get_user_store
from app.core.responses import answer
from app.home.service import home_view

bp = Blueprint("home", __name__, url_prefix="/api/v1")


@bp.get("/home")
@require_auth
def home():
    """Return the account identity and its circles"""
    return answer(home_view(get_user_store().get(current_auth().user_id)))
