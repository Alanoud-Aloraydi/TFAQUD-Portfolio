import logging
from datetime import timedelta

import httpx
import jwt

from app.config.services import APPLE_KEY_SETTINGS
from app.config.values import ConfigError


log = logging.getLogger(__name__)

APPLE = "https://appleid.apple.com"

SECRET_LIFE = timedelta(minutes=5)


class AppleTokens:
    """Apple asks that deleting an account also ends its Apple sign-in"""

    def __init__(
        self, *, client_id, team_id, key_id, private_key, clock, client=None
    ):
        self._client_id = client_id
        self._team_id = team_id
        self._key_id = key_id
        self._private_key = private_key
        self._clock = clock
        self._client = client or httpx.Client(timeout=10)

    def exchange(self, authorization_code: str) -> str | None:
        """The refresh token `revoke` needs later or None"""
        answer = self._post("token", {
            "grant_type": "authorization_code", "code": authorization_code,
        })
        return answer.json().get("refresh_token") if answer else None

    def revoke(self, refresh_token: str) -> None:
        self._post("revoke", {
            "token": refresh_token, "token_type_hint": "refresh_token",
        })

    def _post(self, call: str, form: dict) -> httpx.Response | None:
        """A failure never stops a sign-in or a deletion"""
        try:
            answer = self._client.post(f"{APPLE}/auth/{call}", data={
                "client_id": self._client_id,
                "client_secret": self._client_secret(),
                **form,
            })
        except httpx.HTTPError as error:
            log.warning("Apple %s: %s", call, type(error).__name__)
            return None
        if not answer.is_success:
            log.warning("Apple %s: HTTP %s", call, answer.status_code)
            return None
        return answer

    def _client_secret(self) -> str:
        now = self._clock.now()
        return jwt.encode(
            {
                "iss": self._team_id,
                "sub": self._client_id,
                "aud": APPLE,
                "iat": now,
                "exp": now + SECRET_LIFE,
            },
            self._private_key,
            algorithm="ES256",
            headers={"kid": self._key_id},
        )


def create_apple_tokens(config: dict, clock) -> AppleTokens | None:
    """None without the key: the person ends it in the iPhone's settings"""
    missing = [name for name in APPLE_KEY_SETTINGS if not config.get(name)]
    if len(missing) == len(APPLE_KEY_SETTINGS):
        return None
    if missing:
        raise ConfigError(
            "Sign in with Apple also needs: " + ", ".join(missing) + "."
        )
    return AppleTokens(
        client_id=config["APPLE_CLIENT_ID"],
        team_id=config["APPLE_TEAM_ID"],
        key_id=config["APPLE_KEY_ID"],
        private_key=config["APPLE_PRIVATE_KEY"].replace("\\n", "\n"),
        clock=clock,
    )
