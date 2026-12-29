from dataclasses import dataclass

import jwt

from app.core.errors import ServiceUnavailable, ValidationFailed
from app.core.logins import email_address


ISSUERS = {
    "google": ["https://accounts.google.com", "accounts.google.com"],
    "apple": ["https://appleid.apple.com"],
}

KEYS = {
    "google": "https://www.googleapis.com/oauth2/v3/certs",
    "apple": "https://appleid.apple.com/auth/keys",
}

REQUIRED = ["exp", "iat", "iss", "aud", "sub"]


@dataclass(frozen=True)
class Identity:
    """The person Google or Apple vouches for"""

    provider: str
    subject: str
    email: str | None = None  # None unless it is surely theirs now


class IdentityVerifier:
    """Checks the ID token the phone got from one provider"""

    def __init__(self, provider: str, client_id: str, keys=None):
        self._provider = provider
        self._client_id = client_id
        self._keys = keys or jwt.PyJWKClient(KEYS[provider], timeout=10)

    def verify(self, token: str) -> Identity:
        try:
            key = self._keys.get_signing_key_from_jwt(token).key
            claims = jwt.decode(
                token,
                key,
                algorithms=["RS256"],
                audience=self._client_id,
                issuer=ISSUERS[self._provider],
                options={"require": REQUIRED},
            )
        except jwt.PyJWKClientConnectionError:
            raise ServiceUnavailable(code="identity_unavailable") from None
        except jwt.PyJWTError:
            raise ValidationFailed(
                "This sign-in was not accepted.", code="identity_rejected"
            ) from None
        return Identity(
            provider=self._provider,
            subject=claims["sub"],
            email=owned_email(self._provider, claims),
        )


def owned_email(provider: str, claims: dict) -> str | None:
    """The token's email when the provider knows it is still theirs"""
    email = email_address(str(claims.get("email") or ""))
    # Apple writes this as a boolean or as text
    verified = str(claims.get("email_verified")).lower() == "true"
    if email is None or not verified:
        return None
    # Another company's address may have a new owner Google knows nothing of
    if provider == "google" and not (
        email.endswith("@gmail.com") or claims.get("hd")
    ):
        return None
    return email


def create_verifiers(config: dict) -> dict[str, IdentityVerifier]:
    """A verifier for each provider that has a client id in the settings"""
    client_ids = {
        "google": config.get("GOOGLE_CLIENT_ID"),
        "apple": config.get("APPLE_CLIENT_ID"),
    }
    return {
        provider: IdentityVerifier(provider, client_id)
        for provider, client_id in client_ids.items()
        if client_id
    }
