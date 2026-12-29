from app.config.values import ConfigError
from app.mail.base import EmailDeliveryError, EmailSender
from app.mail.brevo import BrevoEmailSender
from app.mail.fake import FakeEmailSender, SentEmail
from app.mail.messages import code_email


def create_email_sender(config: dict) -> EmailSender:
    """The sender the settings name"""
    backend, env = config["EMAIL_BACKEND"], config["APP_ENV"]
    if backend == "fake":
        if env == "production":
            raise ConfigError(
                "The fake email sender cannot be used in production."
            )
        return FakeEmailSender(log_subject=config["FAKE_EMAIL_LOG_CODES"])
    if backend != "brevo":
        raise ConfigError(
            f"Unknown EMAIL_BACKEND {backend!r}. Use 'fake' or 'brevo'."
        )
    if env == "testing":
        raise ConfigError("Tests may only use the fake email sender.")
    api_key, sender = config["BREVO_API_KEY"], config["EMAIL_FROM"]
    if not api_key or not sender:
        raise ConfigError(
            "EMAIL_BACKEND is brevo, so BREVO_API_KEY and EMAIL_FROM are "
            "required."
        )
    return BrevoEmailSender(api_key=api_key, sender=sender)


__all__ = [
    "BrevoEmailSender",
    "EmailDeliveryError",
    "EmailSender",
    "FakeEmailSender",
    "SentEmail",
    "code_email",
    "create_email_sender",
]
