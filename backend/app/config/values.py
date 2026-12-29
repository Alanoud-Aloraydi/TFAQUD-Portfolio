import os

from app.core.logins import email_address


class ConfigError(RuntimeError):
    """The settings are missing or unsafe"""


ENVIRONMENTS = ("development", "testing", "staging", "production")

DEFAULT_ACCESS_TOKEN_MINUTES = 15

DEFAULT_OTP_VALID_SECONDS = 300

DEFAULT_APPLE_CLIENT_ID = "com.tfaqud.tfaqud"

DEFAULT_OTP_MAX_WRONG_TRIES = 3

DEFAULT_OTP_MAX_SENDS_PER_DAY = 20

DEFAULT_OTP_RESEND_WAITS = (30, 60, 120, 300, 600)

DEFAULT_OTP_MAX_SENDS_PER_DEVICE_HOUR = 10

DEFAULT_OTP_MAX_SENDS_PER_IP_HOUR = 30

DEFAULT_REQUESTS_PER_MINUTE_ACCOUNT = 240

DEFAULT_REQUESTS_PER_MINUTE_NETWORK = 300

DEFAULT_DATABASE_STATEMENT_TIMEOUT_MS = 5_000

DEFAULT_DATABASE_LOCK_TIMEOUT_MS = 3_000

DEFAULT_DATABASE_IDLE_IN_TRANSACTION_MS = 30_000

DEFAULT_DATABASE_CONNECT_TIMEOUT_SECONDS = 5

DEFAULT_DATABASE_POOL_TIMEOUT_SECONDS = 5

MIN_SECRET_KEY_LENGTH = 32

DEV_SECRET_KEY = "development-only-secret-key-not-for-real-use"

TEST_SECRET_KEY = "testing-only-secret-key-not-for-real-use!!"


def waits_from_env(name: str, default: tuple[int, ...]) -> tuple[int, ...]:
    raw = os.environ.get(name)
    if raw is None or raw.strip() == "":
        return default
    if raw.strip() == "0":
        return ()
    try:
        waits = tuple(int(part) for part in raw.split(","))
    except ValueError as exc:
        raise ConfigError(
            f"{name} must be whole seconds separated by commas, got {raw!r}."
        ) from exc
    if any(wait <= 0 for wait in waits):
        raise ConfigError(f"{name} must hold numbers greater than zero.")
    return waits


def cap_from_env(name: str, default: int | None) -> int | None:
    raw = os.environ.get(name)
    if raw is not None and raw.strip() == "0":
        return None
    if raw is None or raw == "":
        return default
    return int_from_env(name, 1)


def int_from_env(name: str, default: int) -> int:
    raw = os.environ.get(name)
    if raw is None or raw == "":
        return default
    try:
        value = int(raw)
    except ValueError as exc:
        raise ConfigError(
            f"{name} must be a whole number, got {raw!r}."
        ) from exc
    if value <= 0:
        raise ConfigError(f"{name} must be greater than zero, got {value}.")
    return value


def flag_from_env(name: str) -> bool:
    """Whether the environment variable `name` says yes"""
    value = os.environ.get(name, "").strip().lower()
    return value in ("1", "true", "yes")


def emails_from_env(name: str) -> tuple[str, ...]:
    emails: list[str] = []
    for part in os.environ.get(name, "").split(","):
        if not part.strip():
            continue
        email = email_address(part)
        if email is None:
            raise ConfigError(f"{name} must hold emails separated by commas.")
        emails.append(email)
    return tuple(dict.fromkeys(emails))
