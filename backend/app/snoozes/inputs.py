from datetime import date, time
from typing import Literal
from uuid import UUID

from pydantic import Field, model_validator

from app.core.validation import Dto


class SnoozeRequest(Dto):
    """One dose or reading time put off for `minutes` from now"""

    task: Literal["dose", "measurement"]
    task_id: UUID
    scheduled_on: date
    time_of_day: time | None = None
    minutes: int = Field(ge=1, le=720)

    @model_validator(mode="after")
    def reading_time_given(self):
        """A reading time names its time; a dose's comes from its schedule"""
        if self.task == "measurement" and self.time_of_day is None:
            raise ValueError("A reading time needs its time_of_day.")
        return self
