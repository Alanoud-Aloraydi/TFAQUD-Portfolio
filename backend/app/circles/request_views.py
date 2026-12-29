from datetime import datetime, timedelta

from sqlalchemy import and_, or_, select
from sqlalchemy.orm import Session

from app.care.addressing import addressed_to
from app.circles.views import iso_time
from app.models import Account, CareCircleRequest


DECLINED_VISIBLE_DAYS = 7


def sent_request_view(request: CareCircleRequest) -> dict:
    """A request as the person who sent it sees it"""
    return {
        "id": str(request.id),
        "addressee": request.addressee,
        "proposed_app_mode": request.proposed_app_mode,
        "status": request.status,
        "created_at": iso_time(request.created_at),
        "responded_at": iso_time(request.responded_at),
        "care_circle_id": (
            str(request.care_circle_id) if request.care_circle_id else None
        ),
    }


def received_request_view(
    request: CareCircleRequest, requester: Account
) -> dict:
    """A request as the person it is about (the future patient) sees it"""
    return {
        "id": str(request.id),
        "status": request.status,
        "circle_name": None,
        "proposed_app_mode": request.proposed_app_mode,
        "requested_by": {
            "display_name": requester.display_name,
            "first_name": requester.first_name,
            "last_name": requester.last_name,
            "avatar_code": requester.avatar_code,
        },
        "created_at": iso_time(request.created_at),
    }


def creation_requests_view(
    session: Session, account: Account, now: datetime
) -> dict:
    """Requests the account sent and requests that are for it"""
    request = CareCircleRequest
    recent = now - timedelta(days=DECLINED_VISIBLE_DAYS)
    sent = session.scalars(
        select(request)
        .where(
            request.requested_by_account_id == account.id,
            or_(
                request.status.in_(["pending", "accepted"]),
                and_(
                    request.status == "declined", request.responded_at > recent
                ),
            ),
        )
        .order_by(request.created_at.desc(), request.id)
    ).all()
    received = session.execute(
        select(request, Account)
        .join(Account, Account.id == request.requested_by_account_id)
        .where(
            addressed_to(request, account),
            request.status.in_(["pending", "accepted"]),
        )
        .order_by(request.created_at.desc(), request.id)
    ).all()
    return {
        "sent": [sent_request_view(row) for row in sent],
        "received": [
            received_request_view(row, requester)
            for row, requester in received
        ],
    }
