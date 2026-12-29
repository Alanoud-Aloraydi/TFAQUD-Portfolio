from datetime import date, datetime
from uuid import UUID

from sqlalchemy import func, true, update
from sqlalchemy.orm import Session

from app.care.addressing import addressed_to
from app.core.clock import (
    DEFAULT_ZONE,
    is_zone,
    patient_today,
    require_old_enough,
)
from app.core.errors import ValidationFailed
from app.models import (
    Account,
    CareCircle,
    CareCircleManager,
    CareCircleRequest,
)


def zone_for(time_zone: str | None, current: str | None = None) -> str:
    return time_zone or current or DEFAULT_ZONE


def own_basics(
    account: Account, birth_date: date | None, city: str | None
) -> tuple[date, str]:
    birth_date = birth_date or account.birth_date
    city = city or account.city
    if birth_date is None:
        raise ValidationFailed(
            "Add your birth date first.", code="birth_date_required"
        )
    if city is None:
        raise ValidationFailed(
            "Add your city first.", code="city_required"
        )
    return birth_date, city


def patient_names(
    first_name: str | None, last_name: str | None
) -> tuple[str, str]:
    """Both names of a patient without an account"""
    first, last = (first_name or "").strip(), (last_name or "").strip()
    if not first or not last:
        raise ValidationFailed(
            "Both patient names are required.", code="patient_name_required"
        )
    return first, last


class CircleBuilder:
    """Makes a circle with its patient and its managers"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now
        self.superseded_requests: list[UUID] = []

    def create_circle(
        self,
        name: str | None,
        birth_date: date,
        city: str,
        managers: set[UUID],
        patient_account: Account | None = None,
        leader: UUID | None = None,
        first_name: str | None = None,
        last_name: str | None = None,
        time_zone: str | None = None,
        completing: UUID | None = None,
    ) -> CareCircle:
        if patient_account is not None and not (name or "").strip():
            raise ValidationFailed(
                "The circle name cannot be blank.", code="invalid_circle_name"
            )
        circle = CareCircle(
            name=name.strip() if patient_account is not None else None,
            account_id=patient_account.id if patient_account else None,
            leader_account_id=(
                leader if leader is not None else min(managers, default=None)
            ),
            time_zone=zone_for(time_zone),
        )
        self.check_patient_basics(circle, birth_date, city)
        if patient_account is not None:
            patient_account.birth_date = birth_date
            patient_account.city = city.strip()
        else:
            circle.first_name = first_name
            circle.last_name = last_name
            circle.birth_date = birth_date
            circle.city = city.strip()
        self.session.add(circle)
        self.session.flush()
        for manager_id in sorted(managers):
            self.session.add(
                CareCircleManager(
                    care_circle_id=circle.id, account_id=manager_id
                )
            )
        self.session.flush()
        self.superseded_requests = []
        if patient_account:
            request = CareCircleRequest
            self.superseded_requests = list(self.session.scalars(
                update(request)
                .where(
                    addressed_to(request, patient_account),
                    request.status.in_(["pending", "accepted"]),
                    request.id != completing if completing else true(),
                )
                .values(
                    status="superseded",
                    responded_at=func.coalesce(request.responded_at, self.now),
                    responded_by_account_id=func.coalesce(
                        request.responded_by_account_id, patient_account.id
                    ),
                )
                .returning(request.id)
            ))
        return circle

    def check_patient_basics(
        self, circle: CareCircle, birth_date: date, city: str
    ) -> None:
        if not city.strip():
            raise ValidationFailed(
                "The city cannot be blank.", code="invalid_city"
            )
        if not is_zone(circle.time_zone):
            raise ValidationFailed(
                "The time zone is not a known IANA zone.",
                code="invalid_time_zone",
            )
        if birth_date > patient_today(circle, self.now):
            raise ValidationFailed(
                "The birth date cannot be in the future.",
                code="invalid_birth_date",
            )
        if circle.account_id is not None:
            require_old_enough(birth_date, patient_today(circle, self.now))
