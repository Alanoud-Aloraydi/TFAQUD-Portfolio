import threading
import uuid
from dataclasses import replace
from datetime import datetime

from app.auth.otp_store import (
    AttemptsExhausted,
    OtpRequest,
    OtpSend,
    OtpStore,
    SendClaim,
    SendRules,
    judge_send,
    next_send_at,
)


class InMemoryOtpStore(OtpStore):

    def __init__(self):
        self._lock = threading.Lock()
        self._requests: dict[str, OtpRequest] = {}
        self._sends: dict[str, OtpSend] = {}

    def get_request(self, request_id: str) -> OtpRequest | None:
        """The request with this id or None"""
        with self._lock:
            return self._requests.get(request_id)

    def claim_send(
        self,
        request_id: str | None,
        email: str,
        now: datetime,
        window_start: datetime,
        max_sends: int,
        *,
        max_tries: int | None = None,
        rules: SendRules | None = None,
    ) -> SendClaim:
        with self._lock:
            if request_id is not None:
                self._check_resend(request_id, email, max_tries)
            judged = rules or SendRules()
            since, known = self._counted_since(email, window_start, rules)
            email_times = self._email_times(email, since, known, judged)
            device_times, ip_times = self._requester_times(now, rules, known)
            window = now - window_start
            retry_at, reason = judge_send(
                now, email_times, window, max_sends, judged, device_times,
                ip_times,
            )
            if retry_at is not None:
                return SendClaim(
                    granted=False, retry_at=retry_at, reason=reason
                )
            if request_id is None:
                request_id = self._open_request(email, now)
            send = self._reserve(request_id, email, now, judged)
            return SendClaim(
                granted=True,
                request_id=request_id,
                send_id=send.id,
                next_send_at=next_send_at(
                    now, email_times, window, max_sends, judged
                ),
            )

    def _check_resend(
        self, request_id: str, email: str, max_tries: int | None
    ) -> None:
        request = self._requests.get(request_id)
        if (
            request is None
            or request.email != email
            or request.status != "pending"
        ):
            raise KeyError(request_id)
        if max_tries is not None and request.wrong_tries >= max_tries:
            raise AttemptsExhausted()

    def _counted_since(
        self, email: str, window_start: datetime, rules: SendRules | None
    ) -> tuple[datetime, bool]:
        if rules is None:
            return window_start, False
        since = window_start
        verified = [
            r.verified_at
            for r in self._requests.values()
            if r.email == email and r.verified_at is not None
        ]
        if verified:
            since = max(since, max(verified))
        known = bool(rules.device_id) and any(
            s.email == email
            and s.device_id == rules.device_id
            and self._requests[s.request_id].verified_at is not None
            for s in self._sends.values()
        )
        return since, known

    def _email_times(
        self, email: str, since: datetime, known: bool, rules: SendRules
    ) -> list[datetime]:
        return [
            s.created_at
            for s in self._sends.values()
            if s.email == email
            and s.created_at > since
            and s.status != "failed"
            and (not known or s.device_id == rules.device_id)
        ]

    def _requester_times(
        self, now: datetime, rules: SendRules | None, known: bool
    ) -> tuple[list[datetime], list[datetime]]:
        device_times: list[datetime] = []
        ip_times: list[datetime] = []
        if rules is None:
            return device_times, ip_times
        start = now - rules.requester_window
        live = [
            s
            for s in self._sends.values()
            if s.created_at > start and s.status != "failed"
        ]
        if rules.device_id:
            device_times = [
                s.created_at for s in live if s.device_id == rules.device_id
            ]
        if rules.client_ip and not known:
            ip_times = [
                s.created_at for s in live if s.client_ip == rules.client_ip
            ]
        return device_times, ip_times

    def _open_request(self, email: str, now: datetime) -> str:
        for key, request in self._requests.items():
            if request.email == email and request.status == "pending":
                self._requests[key] = replace(request, status="superseded")
        request_id = uuid.uuid4().hex
        self._requests[request_id] = OtpRequest(
            id=request_id, email=email, created_at=now
        )
        return request_id

    def _reserve(
        self, request_id: str, email: str, now: datetime, rules: SendRules
    ) -> OtpSend:
        send = OtpSend(
            id=uuid.uuid4().hex,
            request_id=request_id,
            email=email,
            created_at=now,
            device_id=rules.device_id,
            client_ip=rules.client_ip,
        )
        self._sends[send.id] = send
        return send

    def release_send(self, send_id: str) -> None:
        with self._lock:
            send = self._sends.get(send_id)
            if send is not None and send.status == "reserved":
                self._sends[send_id] = replace(send, status="failed")

    def mark_sent(self, send_id, at, expires_at, code_hash):
        with self._lock:
            send = self._sends.get(send_id)
            if send is None or send.status != "reserved":
                return
            self._sends[send_id] = replace(send, status="sent", sent_at=at)
            request = self._requests[send.request_id]
            if request.status == "pending":
                self._requests[request.id] = replace(
                    request, expires_at=expires_at, code_hash=code_hash
                )

    def claim_try(self, request_id: str, max_tries: int) -> bool:
        """Count one try on an open request with tries left; False otherwise"""
        with self._lock:
            request = self._requests.get(request_id)
            if (
                request is None
                or request.status != "pending"
                or request.wrong_tries >= max_tries
            ):
                return False
            self._requests[request_id] = replace(
                request, wrong_tries=request.wrong_tries + 1
            )
            return True

    def mark_verified(self, request_id: str, at: datetime) -> bool:
        with self._lock:
            request = self._requests.get(request_id)
            if request is None or request.status != "pending":
                return False
            self._requests[request_id] = replace(
                request, status="verified", verified_at=at
            )
            return True
