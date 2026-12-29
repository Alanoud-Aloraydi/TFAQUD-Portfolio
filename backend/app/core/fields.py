import re
import unicodedata
from datetime import date
from typing import Annotated

from pydantic import AfterValidator, BeforeValidator, Field
from pydantic_core import PydanticCustomError

from app.core.logins import email_address, login, username


_ISO_DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")

_OLDEST_BIRTH = date(1900, 1, 1)


def line_text(
    max_length: int,
    code: str = "invalid_text",
    message: str = (
        "The text cannot contain line breaks or control characters."
    ),
):
    """A text of one line with at most `max_length` characters"""

    def one_line(value: str) -> str:
        if any(unicodedata.category(letter) == "Cc" for letter in value):
            raise PydanticCustomError(code, message)
        return value

    return Annotated[
        str,
        Field(min_length=1, max_length=max_length),
        AfterValidator(one_line),
    ]


def _iso_date_only(value):
    if not isinstance(value, str) or not _ISO_DATE.fullmatch(value):
        raise PydanticCustomError(
            "invalid_date", "The date must be written as YYYY-MM-DD."
        )
    return value


_SAUDI_MOBILE = re.compile(r"\+9665[0-9]{8}")


def _saudi_mobile(value: str) -> str:
    if not _SAUDI_MOBILE.fullmatch(value):
        raise PydanticCustomError(
            "invalid_phone",
            "The phone number must be a Saudi mobile number in the form "
            "+9665XXXXXXXX.",
        )
    return value


Phone = Annotated[str, Field(max_length=32), AfterValidator(_saudi_mobile)]


def _read_by(read, code: str, message: str):
    """A text that `read` turns into the form the server keeps"""

    def checked(value: str) -> str:
        kept = read(value)
        if kept is None:
            raise PydanticCustomError(code, message)
        return kept

    return Annotated[str, Field(max_length=254), AfterValidator(checked)]


Email = _read_by(email_address, "invalid_email", "This is not an email.")

Username = _read_by(
    username,
    "invalid_username",
    "A username has 3 to 20 English letters, digits, dots or underscores "
    "and starts with a letter.",
)

Login = _read_by(
    login, "invalid_login", "This is neither an email nor a username."
)

Name50 = line_text(50)

City = line_text(60)

TimeZone = line_text(64)

OtherText = line_text(100)

BirthDate = Annotated[
    date, BeforeValidator(_iso_date_only), Field(ge=_OLDEST_BIRTH)
]

Flag = Annotated[bool, Field(strict=True)]
