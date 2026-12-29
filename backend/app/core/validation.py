from datetime import date
from typing import TypeVar
from uuid import UUID

from flask import request
from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    ValidationError,
    model_validator,
)

from app.core.errors import BadRequest, NotFound, ValidationFailed


class Dto(BaseModel):
    """Base class for request bodies"""

    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


MAX_RANGE_DAYS = 35


class DateRange(Dto):
    """The first and last day of a list request"""

    from_date: date = Field(alias="from")
    to_date: date = Field(alias="to")

    @model_validator(mode="after")
    def valid_range(self):
        """The range runs forward and covers at most MAX_RANGE_DAYS days"""
        if self.to_date < self.from_date:
            raise ValueError("The end date cannot precede the start date.")
        if (self.to_date - self.from_date).days >= MAX_RANGE_DAYS:
            raise ValueError(
                f"A request can cover at most {MAX_RANGE_DAYS} days."
            )
        return self


T = TypeVar("T", bound=Dto)


def parse_json_body(model: type[T]) -> T:
    data = request.get_json(silent=True)
    if data is None:
        raise BadRequest(
            "The request body must be valid JSON with the header "
            "'Content-Type: application/json'.",
            code="invalid_json",
        )
    return _checked(model, data)


def parse_query(model: type[T], code: str | None = None) -> T:
    """Check the query of the URL like a request body"""
    return _checked(model, request.args.to_dict(), code)


def _checked(model: type[T], data, code: str | None = None) -> T:
    try:
        return model.model_validate(data)
    except ValidationError as exc:
        details = [
            {
                "field": ".".join(str(part) for part in err["loc"]) or "body",
                "code": err["type"],
                "message": err["msg"],
            }
            for err in exc.errors()
        ]
        raise ValidationFailed(code=code, details=details) from exc


def parse_optional_json_body(model: type[T]) -> T:
    """Like `parse_json_body` but a request with no body uses the defaults"""
    if not request.get_data():
        return model()
    return parse_json_body(model)


def parse_uuid(value: str, what: str | None = None) -> UUID:
    """Parse an id from the URL or answer not found"""
    try:
        return UUID(value)
    except (ValueError, TypeError, AttributeError):
        message = f"The {what} does not exist." if what else None
        raise NotFound(message) from None
