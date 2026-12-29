from flask import current_app


def get_clock():
    """The clock of the app: the real one or the test's"""
    return current_app.extensions["clock"]


def get_session_service():
    """The service that issues refreshes and revokes sign-in sessions"""
    return current_app.extensions["session_service"]


def get_circle_access():
    """The service that answers which role an account has in a circle"""
    return current_app.extensions["circle_access"]


def get_sign_in_service():
    """The service that signs a person in"""
    return current_app.extensions["sign_in_service"]


def get_apple_tokens():
    """Ends Apple sign-ins or none without Apple's key"""
    return current_app.extensions["apple_tokens"]


def get_user_store():
    """Where the accounts are kept"""
    return current_app.extensions["user_store"]


def get_push_sender():
    """The push sender: Apple's or the one that sends nothing"""
    return current_app.extensions["push_sender"]


def get_bucket():
    """The bucket of the files or none when the database keeps them"""
    return current_app.extensions["bucket"]


def server_reminders_on() -> bool:
    """Whether this server sends the reminders itself"""
    asked = bool(current_app.config.get("SERVER_REMINDERS"))
    return asked and bool(get_push_sender().enabled)
