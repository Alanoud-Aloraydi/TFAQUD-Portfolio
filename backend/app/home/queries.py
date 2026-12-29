from uuid import UUID

from sqlalchemy import select

from app.care.leader import AREAS
from app.care.naming import name_for
from app.models import Account, CareCircle, CareCircleManager


def circle_rows(session, account_id: UUID):
    memberships = select(CareCircleManager.care_circle_id).where(
        CareCircleManager.account_id == account_id
    )
    receives_care = select(CareCircle.id).where(
        CareCircle.account_id == account_id
    )
    return session.execute(
        select(
            CareCircle.id,
            CareCircle.name,
            CareCircle.avatar_code,
            CareCircle.account_id,
            CareCircle.first_name,
            CareCircle.time_zone,
            Account.display_name,
            Account.first_name.label("account_first_name"),
            Account.avatar_code.label("account_avatar_code"),
        )
        .outerjoin(Account, Account.id == CareCircle.account_id)
        .where(CareCircle.id.in_(memberships.union(receives_care)))
    )


def circle_item(row, account_id: UUID, access: dict) -> dict:
    """One circle as the home screen shows it"""
    areas = access.get(row.id, {area: False for area in AREAS})
    return {
        "id": str(row.id),
        "name": name_for(
            account_id,
            own_name=row.name,
            patient_account_id=row.account_id,
            patient_account_name=row.display_name or row.account_first_name,
            patient_first_name=row.first_name,
        ),
        "can_manage_medications": areas["medications"],
        "can_manage_measurements": areas["measurements"],
        "can_manage_appointments": areas["appointments"],
        "is_leader": areas.get("leads", False),
        "patient_has_account": row.account_id is not None,
        "is_patient": row.account_id == account_id,
        "patient_name": (
            row.display_name or row.account_first_name or row.first_name
        ),
        "patient_avatar_code": (
            row.account_avatar_code
            if row.account_id is not None
            else row.avatar_code
        ),
        "time_zone": row.time_zone,
    }
