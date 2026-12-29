from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import field_validator, model_validator

from app.core.validation import DateRange, Dto, parse_uuid
from app.medications.inputs import (
    DoseUnit,
    DoseValue,
    OptionalText250,
    SkipReason,
    english_decimal,
)


class DoseRecordRequest(Dto):

    outcome: Literal["taken", "skipped"]
    taken_at: datetime | None = None
    skip_reason_code: SkipReason | None = None
    skip_reason_note: OptionalText250 = None

    @model_validator(mode="after")
    def valid_outcome(self):
        if self.outcome == "taken":
            if self.taken_at is None:
                raise ValueError("Taken doses require the actual time.")
            if self.skip_reason_code or self.skip_reason_note:
                raise ValueError("Taken doses cannot include a skip reason.")
        elif self.taken_at is not None:
            raise ValueError("Skipped doses cannot include a taken time.")
        if self.skip_reason_note and self.skip_reason_code != "other":
            raise ValueError("A skip note requires the other reason.")
        return self


class OccurrenceQuery(DateRange):
    """The query of listing doses: some days optionally of one medicine"""

    plan_id: str | None = None

    @property
    def plan_uuid(self) -> UUID | None:
        return parse_uuid(self.plan_id) if self.plan_id else None


class ExtraDoseRequest(Dto):
    """One extra dose: the medicine when it was taken and how much"""

    plan_id: UUID
    taken_at: datetime
    dose_value: DoseValue
    dose_unit: DoseUnit

    @field_validator("dose_value", mode="before")
    @classmethod
    def valid_dose_number(cls, value):
        return english_decimal(value)
