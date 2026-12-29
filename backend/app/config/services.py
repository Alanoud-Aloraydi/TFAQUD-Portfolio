import os

from app.config.values import (
    DEFAULT_ACCESS_TOKEN_MINUTES,
    DEFAULT_APPLE_CLIENT_ID,
    DEFAULT_OTP_MAX_SENDS_PER_DAY,
    DEFAULT_OTP_MAX_SENDS_PER_DEVICE_HOUR,
    DEFAULT_OTP_MAX_SENDS_PER_IP_HOUR,
    DEFAULT_OTP_MAX_WRONG_TRIES,
    DEFAULT_OTP_RESEND_WAITS,
    DEFAULT_OTP_VALID_SECONDS,
    DEFAULT_REQUESTS_PER_MINUTE_ACCOUNT,
    DEFAULT_REQUESTS_PER_MINUTE_NETWORK,
    cap_from_env,
    emails_from_env,
    flag_from_env,
    int_from_env,
    waits_from_env,
)


BUCKET_SETTINGS = (
    "BUCKET_ENDPOINT", "BUCKET_NAME", "BUCKET_REGION",
    "BUCKET_ACCESS_KEY_ID", "BUCKET_SECRET_ACCESS_KEY",
)

APPLE_KEY_SETTINGS = ("APPLE_TEAM_ID", "APPLE_KEY_ID", "APPLE_PRIVATE_KEY")

SIGN_IN_KEYS = (
    "BREVO_API_KEY", "EMAIL_FROM", "GOOGLE_CLIENT_ID", *APPLE_KEY_SETTINGS,
)


def sign_in_settings(env_name: str) -> dict:
    """The sign-in part of the settings for `env_name`"""
    testing = env_name == "testing"
    return {
        "ACCESS_TOKEN_MINUTES": int_from_env(
            "ACCESS_TOKEN_MINUTES", DEFAULT_ACCESS_TOKEN_MINUTES
        ),
        "EMAIL_BACKEND": os.environ.get("EMAIL_BACKEND") or "fake",
        **{
            name: None if testing
            else os.environ.get(name, "").strip() or None
            for name in SIGN_IN_KEYS
        },
        "APPLE_CLIENT_ID": (
            os.environ.get("APPLE_CLIENT_ID") or DEFAULT_APPLE_CLIENT_ID
        ),
        "OTP_VALID_SECONDS": int_from_env(
            "OTP_VALID_SECONDS", DEFAULT_OTP_VALID_SECONDS
        ),
        "OTP_MAX_WRONG_TRIES": int_from_env(
            "OTP_MAX_WRONG_TRIES", DEFAULT_OTP_MAX_WRONG_TRIES
        ),
        "OTP_MAX_SENDS_PER_DAY": int_from_env(
            "OTP_MAX_SENDS_PER_DAY", DEFAULT_OTP_MAX_SENDS_PER_DAY
        ),
        "OTP_RESEND_WAITS": waits_from_env(
            "OTP_RESEND_WAITS", () if testing else DEFAULT_OTP_RESEND_WAITS
        ),
        "OTP_MAX_SENDS_PER_DEVICE_HOUR": cap_from_env(
            "OTP_MAX_SENDS_PER_DEVICE_HOUR",
            None if testing else DEFAULT_OTP_MAX_SENDS_PER_DEVICE_HOUR,
        ),
        "OTP_MAX_SENDS_PER_IP_HOUR": cap_from_env(
            "OTP_MAX_SENDS_PER_IP_HOUR",
            None if testing else DEFAULT_OTP_MAX_SENDS_PER_IP_HOUR,
        ),
        "CLIENT_IP_HEADER": os.environ.get("CLIENT_IP_HEADER", "").strip(),
        "FAKE_EMAIL_LOG_CODES": env_name == "development"
        or (env_name == "staging" and flag_from_env("FAKE_EMAIL_LOG_CODES")),
    }


def protection_settings(env_name: str) -> dict:
    """How many requests one account and one network may make a minute"""
    testing = env_name == "testing"
    return {
        "REQUESTS_PER_MINUTE_ACCOUNT": cap_from_env(
            "REQUESTS_PER_MINUTE_ACCOUNT",
            None if testing else DEFAULT_REQUESTS_PER_MINUTE_ACCOUNT,
        ),
        "REQUESTS_PER_MINUTE_NETWORK": cap_from_env(
            "REQUESTS_PER_MINUTE_NETWORK",
            None if testing else DEFAULT_REQUESTS_PER_MINUTE_NETWORK,
        ),
    }


def service_settings(env_name: str) -> dict:
    """The push files demo scan and background part of the settings"""
    return {
        "PUSH_BACKEND": os.environ.get("PUSH_BACKEND", "none"),
        "ONESIGNAL_APP_ID": os.environ.get("ONESIGNAL_APP_ID"),
        "ONESIGNAL_API_KEY": os.environ.get("ONESIGNAL_API_KEY"),
        **{
            name: os.environ.get(name, "").strip() or None
            for name in BUCKET_SETTINGS
            if env_name != "testing"
        },
        "SERVER_REMINDERS": os.environ.get(
            "SERVER_REMINDERS", "true"
        ).strip().lower() in ("1", "true", "yes"),
        "DEMO_SIGN_IN_CODE": (
            os.environ.get("DEMO_SIGN_IN_CODE", "").strip() or None
        ),
        "DEMO_SIGN_IN_EMAILS": emails_from_env("DEMO_SIGN_IN_EMAILS"),
        "REVIEW_SIGN_IN_EMAILS": emails_from_env("REVIEW_SIGN_IN_EMAILS"),
        "REVIEW_SIGN_IN_CODE": (
            os.environ.get("REVIEW_SIGN_IN_CODE", "").strip() or None
        ),
        "TICK_SECRET": os.environ.get("TICK_SECRET"),
        "KEEP_AWAKE_URL": os.environ.get("KEEP_AWAKE_URL") or None,
        "SCAN_EVERY_SECONDS": int(
            os.environ.get("SCAN_EVERY_SECONDS")
            or (60 if env_name in ("staging", "production") else 0)
        ),
        "BACKGROUND_INLINE": env_name == "testing",
    }
