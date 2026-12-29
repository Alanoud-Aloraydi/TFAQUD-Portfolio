from app.auth.apple_tokens import create_apple_tokens
from app.auth.codes import CodeLimits, CodeService
from app.auth.identity import create_verifiers
from app.auth.sign_in import SignInService


def fixed_codes(config: dict, demo_emails=()) -> dict[str, str]:
    """The emails that sign in with a code of the settings"""
    codes = {}
    if config.get("DEMO_SIGN_IN_CODE"):
        emails = (*demo_emails, *config["DEMO_SIGN_IN_EMAILS"])
        codes.update(dict.fromkeys(emails, config["DEMO_SIGN_IN_CODE"]))
    if config.get("REVIEW_SIGN_IN_CODE"):
        emails = config["REVIEW_SIGN_IN_EMAILS"]
        codes.update(dict.fromkeys(emails, config["REVIEW_SIGN_IN_CODE"]))
    return codes


def create_sign_in_service(
    config: dict, *, otp_store, user_store, email_sender, session_service,
    clock, demo_emails, transaction,
) -> tuple[SignInService, object]:
    """The sign-in service and what ends Apple sign-ins"""
    codes = CodeService(
        otp_store,
        email_sender,
        clock,
        secret=config["SECRET_KEY"],
        limits=CodeLimits(
            valid_seconds=config["OTP_VALID_SECONDS"],
            max_wrong_tries=config["OTP_MAX_WRONG_TRIES"],
            max_sends_per_day=config["OTP_MAX_SENDS_PER_DAY"],
            resend_waits=config["OTP_RESEND_WAITS"],
            max_sends_per_device_hour=config["OTP_MAX_SENDS_PER_DEVICE_HOUR"],
            max_sends_per_ip_hour=config["OTP_MAX_SENDS_PER_IP_HOUR"],
        ),
        fixed_codes=fixed_codes(config, demo_emails),
    )
    apple_tokens = create_apple_tokens(config, clock)
    service = SignInService(
        codes,
        user_store,
        session_service,
        clock,
        verifiers=create_verifiers(config),
        apple_tokens=apple_tokens,
        transaction=transaction,
    )
    return service, apple_tokens
