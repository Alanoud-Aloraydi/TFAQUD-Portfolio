import re


_EMAIL = re.compile(r"[^@\s]+@[^@\s]+\.[^@\s]+")

_USERNAME = re.compile(r"[a-z][a-z0-9_.]{2,19}")


def email_address(text: str) -> str | None:
    """`text` as the server keeps an email or None when it is not one"""
    email = text.strip().lower()
    if len(email) <= 254 and email.isascii() and _EMAIL.fullmatch(email):
        return email
    return None


def username(text: str) -> str | None:
    """`text` as the server keeps a username or None when it is not one"""
    name = text.strip().lower().removeprefix("@")
    return name if _USERNAME.fullmatch(name) else None


def login(text: str) -> str | None:
    """The email or the username a person typed; only an email has an @"""
    return email_address(text) or username(text)
