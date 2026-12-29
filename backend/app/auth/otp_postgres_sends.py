import hashlib
from uuid import UUID, uuid4

from sqlalchemy import func, select, text

from app.models import OtpRequest as OtpRequestRow, OtpSend


def request_key(value):
    """Treat malformed public identifiers as missing records"""
    try:
        return UUID(value)
    except (ValueError, TypeError, AttributeError):
        return None


def lock_email(session, email):
    """Serialize quota claims of one email including new ones"""
    digest = hashlib.sha256(email.encode()).digest()[:8]
    session.execute(
        text("SELECT pg_advisory_xact_lock(:key)"),
        {"key": int.from_bytes(digest, "big", signed=True)},
    )


def reserve(session, row, now, rules):
    send = OtpSend(
        id=uuid4(),
        otp_request_id=row.id,
        created_at=now,
        device_id=rules.device_id,
        client_ip=rules.client_ip,
    )
    session.add(send)
    session.flush()
    return send


def counted_since(session, email, window_start, rules):
    if rules is None:
        return window_start, False
    since = window_start
    verified = session.scalar(
        select(func.max(OtpRequestRow.verified_at)).where(
            OtpRequestRow.email == email
        )
    )
    if verified is not None:
        since = max(since, verified)
    return since, _is_known_device(session, email, rules.device_id)


def email_times(session, email, since, known, rules):
    counted = select(OtpSend.created_at).join(
        OtpRequestRow,
        OtpRequestRow.id == OtpSend.otp_request_id,
    ).where(
        OtpRequestRow.email == email,
        OtpSend.status != "failed",
        OtpSend.created_at > since,
    )
    if known:
        counted = counted.where(OtpSend.device_id == rules.device_id)
    return list(session.scalars(counted))


def _is_known_device(session, email, device_id):
    if not device_id:
        return False
    return session.scalar(
        select(OtpSend.id)
        .join(
            OtpRequestRow, OtpRequestRow.id == OtpSend.otp_request_id
        )
        .where(
            OtpRequestRow.email == email,
            OtpRequestRow.verified_at.is_not(None),
            OtpSend.device_id == device_id,
        )
        .limit(1)
    ) is not None


def asker_times(session, column, value, start):
    if not value:
        return []
    return list(
        session.scalars(
            select(OtpSend.created_at).where(
                column == value,
                OtpSend.status != "failed",
                OtpSend.created_at > start,
            )
        )
    )
