from typing import Literal

from pydantic import model_validator

from app.core.fields import (
    BirthDate,
    City,
    Flag,
    Phone,
    TimeZone,
    Username,
    line_text,
)
from app.core.validation import Dto


def _name(max_length: int):
    return line_text(
        max_length,
        "invalid_name",
        "A name cannot contain line breaks or control characters.",
    )


class ProfileRequest(Dto):
    """The body of PUT /api/v1/accounts/me/profile"""

    first_name: _name(50)
    last_name: _name(50)
    display_name: _name(30)
    birth_date: BirthDate | None = None
    city: City | None = None
    time_zone: TimeZone | None = None
    username: Username | None = None
    phone_number: Phone | None = None  # null forgets it; left out it stays

    @model_validator(mode="after")
    def _zone_with_city(self):
        if self.time_zone is not None and self.city is None:
            raise ValueError("Send the time zone with the city.")
        return self

    def changes(self) -> dict:
        """The account's fields to change"""
        changes = self.model_dump(
            exclude_none=True, exclude={"time_zone", "phone_number"}
        )
        if "phone_number" in self.model_fields_set:
            changes["phone_number"] = self.phone_number
        return changes


class PolicyRequest(Dto):
    """The body of POST /api/v1/accounts/me/policy"""

    version: line_text(20)


class DeleteAccountInput(Dto):

    patient_choice: Literal["delete", "continue"] | None = None
    delete_last_managed_circles: Flag = False
