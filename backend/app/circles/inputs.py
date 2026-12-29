from typing import Literal
from uuid import UUID

from pydantic import model_validator

from app.care.leader import AREAS
from app.core.fields import (
    BirthDate,
    City,
    Flag,
    Login,
    Name50,
    TimeZone,
    line_text,
)
from app.core.validation import Dto
from app.medical.inputs import MedicalProfileInput


CircleName = line_text(60)

AppMode = Literal["detailed", "simplified"]


class EditAreasInput(Dto):
    """What a member may edit area by area; an area left out stays"""

    medications: Flag | None = None
    measurements: Flag | None = None
    appointments: Flag | None = None


class MemberAccessInput(Dto):

    edit_access: EditAreasInput | None = None
    can_edit: Flag | None = None

    @model_validator(mode="after")
    def one_form(self):
        """Exactly one of the two"""
        if (self.edit_access is None) == (self.can_edit is None):
            raise ValueError("Send either edit_access or can_edit.")
        return self

    def areas(self) -> dict[str, bool]:
        """The areas to change with their new value"""
        if self.can_edit is not None:
            return dict.fromkeys(AREAS, self.can_edit)
        return self.edit_access.model_dump(exclude_none=True)


class LeaderInput(Dto):
    """The member the leader hands the circle to"""

    account_id: UUID


class LeaveCircleInput(Dto):

    confirm_delete: Flag = False


class InviteInput(Dto):
    """The body of inviting another manager by email or username"""

    addressee: Login


class RespondInput(Dto):
    """The body of answering a request or an invitation: accept or decline"""

    accept: Flag


class CircleRequestInput(Dto):
    """The body of asking a patient to make their circle"""

    addressee: Login
    proposed_app_mode: AppMode


class _Place(Dto):

    city: City
    time_zone: TimeZone | None = None


class _PatientBasics(_Place):

    birth_date: BirthDate
    medical_profile: MedicalProfileInput | None = None


class _OwnBasics(Dto):

    birth_date: BirthDate | None = None
    city: City | None = None
    time_zone: TimeZone | None = None
    medical_profile: MedicalProfileInput | None = None


class CreateSelfCircleInput(_OwnBasics):
    """The body of creating one's own circle (the caller is the patient)"""

    name: CircleName


class CreateOfflineCircleInput(_PatientBasics):
    """The body of creating a circle for a patient without an account"""

    name: CircleName | None = None
    patient_first_name: Name50
    patient_last_name: Name50


class CompleteRequestInput(_OwnBasics):
    """The body of the patient accepting a request to make their circle"""

    name: CircleName | None = None


class PatientUpdateInput(_Place):
    """The body of changing the patient's details"""

    birth_date: BirthDate
    first_name: Name50 | None = None
    last_name: Name50 | None = None


class RenameCircleInput(Dto):
    """The body of renaming a circle"""

    name: CircleName
