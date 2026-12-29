import hmac

from flask import current_app, request

from app.core.errors import NotFound


def require_tick_secret() -> None:
    """Hide the internal endpoints from anyone without the secret"""
    secret = current_app.config.get("TICK_SECRET")
    given = request.headers.get("X-Tick-Secret", "")
    if not secret or not hmac.compare_digest(given, secret):
        raise NotFound()
