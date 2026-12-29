from pydantic import field_validator

from app.core.validation import Dto


AVATAR_CODES = frozenset((
    "w1_1", "w1_3", "w6_1", "w6_3", "w7_1", "w7_3",
    "m1_1", "m1_3", "m2_1", "m2_3", "m6_1", "m6_3",
    "sh_1", "sh_3", "gh_3",
))


class AvatarRequest(Dto):
    """One selected local avatar asset"""

    avatar_code: str

    @field_validator("avatar_code")
    @classmethod
    def valid_code(cls, value: str) -> str:
        """Accept only an avatar the app offers"""
        if value not in AVATAR_CODES:
            raise ValueError("Unknown avatar code.")
        return value
