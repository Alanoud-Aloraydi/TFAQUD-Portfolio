from flask import Flask, current_app, request

from app.core import metrics
from app.core.errors import TooManyRequests
from app.core.rate_limit import RateLimiter


MAX_JSON_BYTES = 256 * 1024

_YEAR_SECONDS = 365 * 24 * 60 * 60

_HEADERS = {
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
    "Content-Security-Policy": (
        "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; "
        "form-action 'none'; frame-ancestors 'none'"
    ),
}


def register_protection(app: Flask) -> None:
    """The limits and headers every request and answer gets"""
    app.config["MAX_CONTENT_LENGTH"] = MAX_JSON_BYTES
    app.extensions["account_limiter"] = _limiter(
        app.config["REQUESTS_PER_MINUTE_ACCOUNT"]
    )
    app.extensions["network_limiter"] = _limiter(
        app.config["REQUESTS_PER_MINUTE_NETWORK"]
    )
    headers = dict(_HEADERS)
    if app.config["APP_ENV"] in ("staging", "production"):
        headers["Strict-Transport-Security"] = f"max-age={_YEAR_SECONDS}"

    @app.after_request
    def add_headers(response):
        for name, value in headers.items():
            response.headers.setdefault(name, value)
        return response


def limit_account(account_id: str) -> None:
    """Refuse an account that asks too often"""
    _limit("account_limiter", account_id)


def limit_network() -> None:
    """Refuse a network that asks too often without a sign-in"""
    _limit("network_limiter", client_ip() or "unknown")


def client_ip() -> str | None:
    header = current_app.config.get("CLIENT_IP_HEADER")
    if header:
        value = request.headers.get(header, "").split(",")[0].strip()
        if value:
            return value[:64]
    return request.remote_addr


def uploaded_bytes(limit: int) -> bytes:
    """The bytes of an uploaded file of at most `limit` bytes"""
    request.max_content_length = limit
    return request.stream.read()


def _limiter(per_minute: int | None) -> RateLimiter | None:
    return RateLimiter(per_minute, burst=per_minute) if per_minute else None


def _limit(name: str, caller: str) -> None:
    limiter = current_app.extensions[name]
    wait = limiter.wait_for(caller) if limiter else 0
    if wait:
        metrics.increment(f"requests.refused.{name}")
        raise TooManyRequests(retry_after=wait)
