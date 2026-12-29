from flask import Blueprint

from app.auth.decorators import require_auth
from app.care.invitations import InvitationService
from app.care.work import care_work
from app.circles.inputs import RespondInput
from app.circles.views import (
    answered_invitation_view,
    received_invitations_view,
)
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid

bp = Blueprint(
    "invitations", __name__, url_prefix="/api/v1/invitations"
)

_NOT_FOUND = "The invitation does not exist."


@bp.get("")
@require_auth
def list_invitations():
    """Pending invitations to manage a circle sent to the caller's number"""
    with care_work() as work:
        view = received_invitations_view(work.session, work.account)
    return answer({"invitations": view})


@bp.post("/<invitation_id>/respond")
@require_auth
def respond(invitation_id):
    """Accept (the caller becomes a manager of the circle) or decline"""
    body = parse_json_body(RespondInput)
    with care_work(hide_forbidden=_NOT_FOUND) as work:
        invitations = InvitationService(work.session, work.now)
        invitation = invitations.respond_invitation(
            work.actor, parse_uuid(invitation_id, "invitation"), body.accept
        )
        view = answered_invitation_view(invitation)
    return answer({"invitation": view})
