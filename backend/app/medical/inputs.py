from typing import Literal

from pydantic import Field

from app.core.fields import Name50, OtherText, Phone
from app.core.validation import Dto
from app.medical.parts import UNSET, Allergies, Conditions, MedicalUpdate
from app.models.circle import BLOOD_TYPES
from app.models.medical import (
    CONDITION_CODES,
    CONTACT_RELATIONS,
    FOOD_ALLERGY_CODES,
    MEDICATION_ALLERGY_CODES,
)


class ConditionsInput(Dto):

    status: Literal["none", "listed"]
    codes: list[Literal[CONDITION_CODES]] = Field(
        default_factory=list, max_length=len(CONDITION_CODES)
    )
    other: OtherText | None = None


class AllergiesInput(Dto):

    status: Literal["none", "listed"]
    medication: list[Literal[MEDICATION_ALLERGY_CODES]] = Field(
        default_factory=list, max_length=len(MEDICATION_ALLERGY_CODES)
    )
    other_medication: OtherText | None = None
    food: list[Literal[FOOD_ALLERGY_CODES]] = Field(
        default_factory=list, max_length=len(FOOD_ALLERGY_CODES)
    )
    other_food: OtherText | None = None


class MedicalProfileInput(Dto):
    """Parts that are left out stay as they are; null clears a part"""

    blood_type: Literal[BLOOD_TYPES] | None = None
    conditions: ConditionsInput | None = None
    allergies: AllergiesInput | None = None

    def to_update(self) -> MedicalUpdate:
        sent = self.model_fields_set
        conditions, allergies = UNSET, UNSET
        if "conditions" in sent:
            conditions = None
            if self.conditions is not None:
                conditions = Conditions(
                    self.conditions.status,
                    tuple(self.conditions.codes),
                    self.conditions.other,
                )
        if "allergies" in sent:
            allergies = None
            if self.allergies is not None:
                allergies = Allergies(
                    self.allergies.status,
                    tuple(self.allergies.medication),
                    self.allergies.other_medication,
                    tuple(self.allergies.food),
                    self.allergies.other_food,
                )
        return MedicalUpdate(
            blood_type=self.blood_type if "blood_type" in sent else UNSET,
            conditions=conditions,
            allergies=allergies,
        )


class EmergencyContactInput(Dto):

    name: Name50
    relation: Literal[CONTACT_RELATIONS]
    relation_other: OtherText | None = None
    phone_number: Phone
