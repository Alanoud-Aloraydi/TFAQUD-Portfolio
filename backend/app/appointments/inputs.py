from datetime import date, datetime, time
from typing import Annotated, Literal
from uuid import UUID

from pydantic import Field, model_validator

from app.core.plan_limits import (
    MAX_REMINDER_LEAD_MINUTES,
    MIN_REMINDER_LEAD_MINUTES,
)
from app.models.appointment import APPOINTMENT_KINDS
from app.core.validation import Dto


class AppointmentRequest(Dto):
    """A single appointment with the circle members going to it if any"""

    specialty: Annotated[str | None, Field(max_length=80)] = None
    kind: str
    other_text: Annotated[str | None, Field(max_length=80)] = None
    scheduled_on: date
    time_of_day: time
    place: Annotated[str | None, Field(max_length=160)] = None
    remote_method: Literal["video", "phone"] | None = None
    reminder_lead_minutes: Annotated[
        int,
        Field(ge=MIN_REMINDER_LEAD_MINUTES, le=MAX_REMINDER_LEAD_MINUTES),
    ] = 60
    companion_account_ids: list[UUID] = Field(default_factory=list)
    also_on: Annotated[list[date], Field(max_length=23)] = Field(
        default_factory=list
    )

    @model_validator(mode="after")
    def valid_location(self):
        """Remote visits have a method; physical visits have a place"""
        if self.kind not in APPOINTMENT_KINDS:
            raise ValueError("Unknown appointment kind.")
        if self.kind == "other":
            if not self.other_text or not self.other_text.strip():
                raise ValueError("A custom appointment type is required.")
        elif self.other_text is not None:
            raise ValueError("A custom type is only valid for other visits.")
        if self.time_of_day.tzinfo is not None:
            raise ValueError("The appointment time must be local time.")
        if len(self.companion_account_ids) != len(
            set(self.companion_account_ids)
        ):
            raise ValueError("Appointment companions must be unique.")
        series = [self.scheduled_on, *self.also_on]
        if len(series) != len(set(series)):
            raise ValueError("Appointment dates must be unique.")
        if self.kind == "remote":
            if self.remote_method is None or self.place is not None:
                raise ValueError("A remote method is required.")
        elif self.remote_method is not None or not (
            self.place and self.place.strip()
        ):
            raise ValueError("A place is required.")
        return self


class AppointmentStatusRequest(Dto):
    """An explicit completion or cancellation"""

    status: Literal["completed", "cancelled"]
    expected_updated_at: datetime


class AppointmentOutcomeRequest(Dto):

    status: Literal["completed", "cancelled", "missed", "scheduled"]
    expected_updated_at: datetime


class ReviseAppointmentRequest(AppointmentRequest):
    """An edit against the version last read by the client"""

    expected_updated_at: datetime


class VisitRequest(Dto):
    """The three editable fields visible in the visit paper"""

    summary: str | None = Field(default=None, max_length=2000)
    recommendations: str | None = Field(default=None, max_length=2000)
    follow_up: str | None = Field(default=None, max_length=500)
