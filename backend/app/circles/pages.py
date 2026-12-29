from uuid import UUID

from app.care.authz import CircleRole
from app.care.work import Work
from app.circles.views import circle_view
from app.medical.profile import MedicalProfileService


def circle_page(work: Work, circle_id: UUID, role: CircleRole) -> dict:
    """The circle page as the asking account sees it"""
    return circle_view(work.session, circle_id, work.actor, role)


def save_medical(work: Work, circle_id: UUID, profile) -> None:
    """Save the optional medical part of a creation request same commit"""
    if profile is not None:
        MedicalProfileService(work.session).update_profile(
            work.actor, circle_id, profile.to_update()
        )
