from uuid import uuid4

from sqlalchemy import update

from app.auth.otp_postgres_sends import (
    asker_times,
    counted_since,
    lock_email,
    email_times,
    request_key,
    reserve,
)
from app.auth.otp_store import (
    AttemptsExhausted,
    OtpRequest,
    OtpStore,
    SendClaim,
    SendRules,
    judge_send,
    next_send_at,
)
from app.core.database import transaction
from app.models import OtpRequest as OtpRequestRow, OtpSend


class PostgresOtpStore(OtpStore):
    """Own short transactions; sending an email holds no database lock"""

    def claim_send(
        self,
        request_id,
        email,
        now,
        window_start,
        max_sends,
        *,
        max_tries=None,
        rules=None
    ):
        judged = rules or SendRules()
        with transaction() as session:
            lock_email(session, email)
            row = (
                self._open_request(session, request_id, email, now, max_tries)
                if request_id is not None
                else None
            )
            since, known = counted_since(
                session, email, window_start, rules
            )
            sent_before = email_times(
                session, email, since, known, judged
            )
            device_times = asker_times(
                session,
                OtpSend.device_id,
                judged.device_id if rules is not None else None,
                now - judged.requester_window,
            )
            ip_times = asker_times(
                session,
                OtpSend.client_ip,
                judged.client_ip if rules is not None and not known else None,
                now - judged.requester_window,
            )
            window = now - window_start
            retry_at, reason = judge_send(
                now, sent_before, window, max_sends, judged,
                device_times, ip_times,
            )
            if retry_at is not None:
                return SendClaim(
                    granted=False,
                    retry_at=retry_at,
                    reason=reason,
                )
            if row is None:
                row = self._open_request(session, None, email, now, max_tries)
            send = reserve(session, row, now, judged)
            return SendClaim(
                granted=True,
                request_id=row.id.hex,
                send_id=send.id.hex,
                next_send_at=next_send_at(
                    now, sent_before, window, max_sends, judged
                ),
            )

    def mark_sent(self, send_id, at, expires_at, code_hash):
        with transaction() as session:
            send = session.get(
                OtpSend, request_key(send_id), with_for_update=True
            )
            if send is None or send.status != "reserved":
                return
            send.status, send.sent_at = "sent", at
            session.execute(
                update(OtpRequestRow)
                .where(
                    OtpRequestRow.id == send.otp_request_id,
                    OtpRequestRow.status == "pending",
                )
                .values(expires_at=expires_at, code_hash=code_hash)
            )

    def release_send(self, send_id):
        """Give a reserved place back: the provider refused so no code left"""
        key = request_key(send_id)
        if key is None:
            return
        with transaction() as session:
            session.execute(
                update(OtpSend)
                .where(
                    OtpSend.id == key,
                    OtpSend.status == "reserved",
                )
                .values(status="failed")
            )

    def get_request(self, request_id):
        key = request_key(request_id)
        if key is None:
            return None
        with transaction() as session:
            row = session.get(OtpRequestRow, key)
            if row is None:
                return None
            return OtpRequest(
                id=row.id.hex,
                email=row.email,
                created_at=row.created_at,
                wrong_tries=row.wrong_try_count,
                verified_at=row.verified_at,
                status=row.status,
                expires_at=row.expires_at,
                code_hash=row.code_hash,
            )

    @staticmethod
    def _open_request(session, request_id, email, now, max_tries):
        if request_id is not None:
            key = request_key(request_id)
            row = (
                session.get(OtpRequestRow, key, with_for_update=True)
                if key
                else None
            )
            if (
                row is None
                or row.email != email
                or row.status != "pending"
            ):
                raise KeyError(request_id)
            if max_tries is not None and row.wrong_try_count >= max_tries:
                raise AttemptsExhausted()
            return row
        session.execute(
            update(OtpRequestRow)
            .where(
                OtpRequestRow.email == email,
                OtpRequestRow.status == "pending",
            )
            .values(status="superseded")
        )
        row = OtpRequestRow(id=uuid4(), email=email, created_at=now)
        session.add(row)
        session.flush()
        return row

    @staticmethod
    def _update_request(request_id, condition, **values):
        key = request_key(request_id)
        if key is None:
            return False
        with transaction() as session:
            return (
                session.execute(
                    update(OtpRequestRow)
                    .where(
                        OtpRequestRow.id == key,
                        OtpRequestRow.status == "pending",
                        condition,
                    )
                    .values(**values)
                ).rowcount
                > 0
            )

    def claim_try(self, request_id, max_tries):
        return self._update_request(
            request_id,
            OtpRequestRow.wrong_try_count < max_tries,
            wrong_try_count=OtpRequestRow.wrong_try_count + 1,
        )

    def mark_verified(self, request_id, at):
        return self._update_request(
            request_id,
            OtpRequestRow.verified_at.is_(None),
            status="verified",
            verified_at=at,
        )
