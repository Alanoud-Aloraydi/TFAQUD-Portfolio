import re
from typing import Annotated, Literal

from pydantic import AfterValidator, Field
from pydantic_core import PydanticCustomError

from app.auth.codes import CODE_LENGTH
from app.core.fields import Login
from app.core.validation import Dto


_CODE_PATTERN = re.compile(rf"^[0-9]{{{CODE_LENGTH}}}$")

_DIGITS_TO_WESTERN = {
    **{0x0660 + i: ord("0") + i for i in range(10)},
    **{0x06F0 + i: ord("0") + i for i in range(10)},
}


def _check_code(value: str) -> str:
    normalized = value.translate(_DIGITS_TO_WESTERN)
    if not _CODE_PATTERN.fullmatch(normalized):
        raise PydanticCustomError(
            "invalid_code_format",
            f"The code must be exactly {CODE_LENGTH} digits.",
        )
    return normalized


Code = Annotated[str, Field(max_length=32), AfterValidator(_check_code)]

VerificationId = Annotated[str, Field(min_length=1, max_length=64)]


class RefreshRequest(Dto):
    """The body of POST /auth/refresh"""

    refresh_token: str


class RequestCodeRequest(Dto):
    """The body of POST /auth/request-code"""

    login: Login
    verification_id: VerificationId | None = None


class VerifyCodeRequest(Dto):
    """The body of POST /auth/verify-code"""

    verification_id: VerificationId
    code: Code


class IdentityRequest(Dto):
    """The body of POST /auth/identity: a Google or Apple sign-in"""

    provider: Literal["google", "apple"]
    id_token: Annotated[str, Field(min_length=1, max_length=8192)]
    authorization_code: Annotated[str, Field(max_length=2048)] | None = None
