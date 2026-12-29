from flask import Blueprint

from app.care.authz import CircleRole, require_circle_role
from app.care.invitations import InvitationService
from app.care.members import MemberService
from app.care.work import care_work
from app.circles.inputs import InviteInput, LeaderInput, MemberAccessInput
from app.circles.pages import circle_page
from app.circles.views import invitation_view
from app.core.responses import answer
from app.core.validation import parse_json_body, parse_uuid
from app.push.messages import invitation_push
from app.push.outbox import queue, send_queued

bp = Blueprint("circle_members", __name__, url_prefix="/api/v1/circles")


@bp.patch("/<circle_id>/members/<account_id>")
@require_circle_role(CircleRole.MANAGER)
def update_member_access(circle_id, account_id):
    body = parse_json_body(MemberAccessInput)
    circle = parse_uuid(circle_id, "care circle")
    with care_work() as work:
        MemberService(work.session).update_member_access(
            work.actor, circle, parse_uuid(account_id, "account"), body.areas()
        )
        view = circle_page(work, circle, CircleRole.MANAGER)
    return answer({"circle": view})


@bp.put("/<circle_id>/leader")
@require_circle_role(CircleRole.MANAGER)
def hand_over_leadership(circle_id):
    body = parse_json_body(LeaderInput)
    circle = parse_uuid(circle_id, "care circle")
    with care_work() as work:
        MemberService(work.session).hand_over_leadership(
            work.actor, circle, body.account_id
        )
        view = circle_page(work, circle, CircleRole.MANAGER)
    return answer({"circle": view})


@bp.delete("/<circle_id>/members/<account_id>")
@require_circle_role(CircleRole.MANAGER)
def remove_member(circle_id, account_id):
    """Remove another member; only the circle's leader"""
    with care_work() as work:
        MemberService(work.session).remove_member(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            parse_uuid(account_id, "account"),
        )
    return "", 204


@bp.post("/<circle_id>/invitations")
@require_circle_role(CircleRole.MANAGER)
def invite_manager(circle_id):
    """Invite the person of an email or a username"""
    body = parse_json_body(InviteInput)
    with care_work() as work:
        invitation = InvitationService(work.session, work.now).invite_manager(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            body.addressee,
        )
        view = invitation_view(invitation)
        queue(work.session, [invitation_push(work.session, invitation)])
    send_queued()
    return answer({"invitation": view}, 201)


@bp.post("/<circle_id>/invitations/<invitation_id>/resend")
@require_circle_role(CircleRole.MANAGER)
def resend_invitation(circle_id, invitation_id):
    """Send a pending invitation again"""
    with care_work() as work:
        invitations = InvitationService(work.session, work.now)
        invitation = invitations.resend_invitation(
            work.actor,
            parse_uuid(circle_id, "care circle"),
            parse_uuid(invitation_id, "invitation"),
        )
        view = invitation_view(invitation)
        queue(work.session, [invitation_push(work.session, invitation)])
    send_queued()
    return answer({"invitation": view})


@bp.delete("/<circle_id>/invitations/<invitation_id>")
@require_circle_role(CircleRole.MANAGER)
def cancel_invitation(circle_id, invitation_id):
    """Withdraw a pending invitation"""
    with care_work() as work:
        InvitationService(work.session, work.now).cancel_invitation(
            work.actor,
            parse_uuid(invitation_id, "invitation"),
            circle_id=parse_uuid(circle_id, "care circle"),
        )
    return "", 204
