from datetime import date, datetime, time
from typing import Annotated, Literal

from pydantic import Field, field_validator, model_validator

from app.core.errors import ValidationFailed
from app.core.plan_limits import DEFAULT_MISSED_AFTER_MINUTES, MissedAfter
from app.core.validation import Dto


Kind = Literal["glucose", "blood_pressure"]

Code = Literal[
    "fasting", "before_meal", "after_meal", "bedtime",
    "before_medicine", "after_medicine", "morning",
    "exertion", "stress", "illness", "other",
]

CODES = Code.__args__

MEAL_STATES = ("fasting", "before_meal", "after_meal", "bedtime")

GLUCOSE_STATES = ("fasting", "before_meal", "after_meal")

PRESSURE_STATES = ("before_medicine", "after_medicine", "morning")

NOT_FOR_BLOOD_PRESSURE = ("fasting", "before_meal", "bedtime")

Value = Annotated[int, Field(ge=1, le=999)]

SYSTOLIC_RANGE = (60, 260)

DIASTOLIC_RANGE = (30, 160)

GLUCOSE_RANGE = (20, 600)

Conditions = Annotated[list[Code], Field(max_length=len(CODES))]

MeasurementState = Literal[
    "fasting", "before_meal", "after_meal",
    "before_medicine", "after_medicine", "morning",
]

SkipReason = Literal[
    "forgotten", "equipment_unavailable", "patient_refused", "unwell",
    "other",
]


def check_conditions(kind: str, conditions: list[str]) -> None:
    """Conditions do not repeat hold one meal state and suit the kind"""
    if len(set(conditions)) != len(conditions):
        raise ValueError("Conditions cannot repeat.")
    if sum(code in MEAL_STATES for code in conditions) > 1:
        raise ValueError("A reading has one meal state at most.")
    if kind == "blood_pressure" and any(
        code in NOT_FOR_BLOOD_PRESSURE for code in conditions
    ):
        raise ValueError("Blood pressure has no fasting or bedtime.")


def in_range(value: int, bounds: tuple[int, int], name: str) -> None:
    """Refuse a number no reading of [name] can be"""
    low, high = bounds
    if not low <= value <= high:
        raise ValueError(
            f"A {name} reading is between {low} and {high}."
        )


class ReadingTime(Dto):
    """One reading time and the planned state of a glucose measurement"""

    time_of_day: time
    measurement_state: MeasurementState | None = None


MAX_READING_TIMES = 6


class PlanRequest(Dto):
    """The reading times of a day and the selected weekdays"""

    kind: Kind
    times: Annotated[
        list[ReadingTime], Field(min_length=1, max_length=MAX_READING_TIMES)
    ]
    weekdays: Annotated[list[int], Field(min_length=1, max_length=7)]
    starts_on: date
    missed_after_minutes: MissedAfter = DEFAULT_MISSED_AFTER_MINUTES

    @property
    def sorted_times(self) -> list[ReadingTime]:
        """The reading times from the earliest of the day"""
        return sorted(self.times, key=lambda item: item.time_of_day)

    @model_validator(mode="after")
    def valid_plan(self):
        """Valid weekdays and reading times that suit the kind"""
        if len(set(self.weekdays)) != len(self.weekdays) or any(
            day < 1 or day > 7 for day in self.weekdays
        ):
            raise ValueError("Weekdays must be unique and between 1 and 7.")
        moments = [item.time_of_day for item in self.times]
        if any(moment.tzinfo is not None for moment in moments):
            raise ValueError("Reading times have no time zone.")
        if len(set(moments)) != len(moments):
            raise ValueError("Reading times cannot repeat.")
        allowed = (
            GLUCOSE_STATES if self.kind == "glucose" else PRESSURE_STATES
        )
        for item in self.times:
            state = item.measurement_state
            if state is not None and state not in allowed:
                raise ValueError(
                    "A reading time needs a state of its own kind."
                )
        return self


class RevisePlanRequest(PlanRequest):

    expected_version_number: Annotated[int, Field(ge=1)]
    effective_from_on: date | None = None


class ReadingRequest(Dto):
    """A recorded reading or an explicit skip"""

    kind: Kind
    outcome: Literal["read", "skipped"]
    measured_at: datetime | None = None
    glucose_value: Value | None = None
    systolic_value: Value | None = None
    diastolic_value: Value | None = None
    conditions: Conditions = []
    other_text: Annotated[str | None, Field(max_length=60)] = None
    note: Annotated[str | None, Field(max_length=250)] = None
    skip_reason_code: SkipReason | None = None
    skip_reason_note: Annotated[str | None, Field(max_length=250)] = None

    @field_validator("other_text", "skip_reason_note")
    @classmethod
    def trimmed(cls, value: str | None) -> str | None:
        """Spaces alone are no words"""
        value = value.strip() if value is not None else None
        return value or None

    @model_validator(mode="after")
    def valid_values(self):
        """A skip has no reading; a reading has the values of its kind"""
        values = (
            self.glucose_value, self.systolic_value, self.diastolic_value
        )
        if self.outcome == "skipped":
            if self.measured_at is not None or any(
                value is not None for value in values
            ):
                raise ValueError("A skipped task has no reading.")
            if self.skip_reason_note and self.skip_reason_code != "other":
                raise ValueError("A skip note requires the other reason.")
        elif self.measured_at is None or (
            self.kind == "glucose"
            and (
                self.glucose_value is None
                or self.systolic_value is not None
                or self.diastolic_value is not None
            )
        ) or (
            self.kind == "blood_pressure"
            and (
                self.glucose_value is not None
                or self.systolic_value is None
                or self.diastolic_value is None
            )
        ):
            raise ValueError("A reading needs values for its kind.")
        elif self.skip_reason_code or self.skip_reason_note:
            raise ValueError("A reading cannot include a skip reason.")
        check_conditions(self.kind, list(self.conditions))
        if self.other_text is not None and "other" not in self.conditions:
            raise ValueError("Words for «أخرى» need «أخرى».")
        if self.outcome == "read":
            if self.kind == "blood_pressure":
                if self.systolic_value <= self.diastolic_value:
                    raise ValueError("Systolic must exceed diastolic.")
                in_range(self.systolic_value, SYSTOLIC_RANGE, "systolic")
                in_range(self.diastolic_value, DIASTOLIC_RANGE, "diastolic")
            else:
                in_range(self.glucose_value, GLUCOSE_RANGE, "glucose")
        return self


def parse_date(value: str) -> date:
    """Parse an ISO calendar date in a path"""
    try:
        return date.fromisoformat(value)
    except (ValueError, TypeError):
        raise ValidationFailed(code="invalid_measurement_date") from None


def parse_time(value: str | None) -> time | None:
    """The reading time of a task «HH:MM» or None when not given"""
    if value is None:
        return None
    try:
        parsed = time.fromisoformat(value)
    except (ValueError, TypeError):
        raise ValidationFailed(code="invalid_measurement_time") from None
    if parsed.tzinfo is not None:
        raise ValidationFailed(code="invalid_measurement_time")
    return parsed
