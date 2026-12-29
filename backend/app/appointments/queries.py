from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.users.accounts import accounts_by_id, recorder_response
from app.appointments.visits import filled_visits
from app.models import Account, CareCircle, CareCircleManager
from app.models.appointment import Appointment, AppointmentCompanion


def companions_for_appointments(
    session: Session, appointment_ids: list[UUID]
) -> dict[UUID, list[dict]]:
    """Resolve selected members in one query including past companions"""
    result: dict[UUID, list[dict]] = {
        appointment_id: [] for appointment_id in appointment_ids
    }
    if not appointment_ids:
        return result
    rows = session.execute(
        select(
            AppointmentCompanion.appointment_id,
            Account.id,
            Account.display_name,
            Account.avatar_code,
        )
        .join(Account, Account.id == AppointmentCompanion.account_id)
        .where(AppointmentCompanion.appointment_id.in_(appointment_ids))
        .order_by(Account.display_name, Account.id)
    )
    for appointment_id, account_id, name, avatar_code in rows:
        result[appointment_id].append({
            "account_id": str(account_id),
            "name": name or "",
            "avatar_code": avatar_code,
        })
    return result


def companions_for_circle(session: Session, circle_id: UUID) -> list[dict]:
    patient_account_id = session.scalar(
        select(CareCircle.account_id).where(CareCircle.id == circle_id)
    )
    query = (
        select(CareCircleManager.account_id, Account.display_name,
               Account.avatar_code)
        .join(Account, Account.id == CareCircleManager.account_id)
        .where(CareCircleManager.care_circle_id == circle_id)
    )
    if patient_account_id is not None:
        query = query.where(CareCircleManager.account_id != patient_account_id)
    rows = session.execute(
        query.order_by(Account.display_name, CareCircleManager.account_id)
    ).all()
    return [
        {"account_id": str(account_id), "name": name or "",
         "avatar_code": code}
        for account_id, name, code in rows
    ]


def patient_has_account(session: Session, circle_id: UUID) -> bool:
    return session.scalar(
        select(CareCircle.account_id).where(CareCircle.id == circle_id)
    ) is not None


def appointments_for_circle(session: Session, circle_id: UUID) -> list[dict]:
    """Return scheduled and historical visits for one patient"""
    appointments = list(session.scalars(
        select(Appointment)
        .where(Appointment.care_circle_id == circle_id)
        .order_by(Appointment.scheduled_on, Appointment.time_of_day)
    ))
    return appointment_views(session, appointments)


def appointment_views(
    session: Session, appointments: list[Appointment]
) -> list[dict]:
    """The visits with their people and whether each paper is written"""
    ids = [item.id for item in appointments]
    companions = companions_for_appointments(session, ids)
    filled = filled_visits(session, ids)
    accounts = accounts_by_id(
        session,
        {
            account_id
            for item in appointments
            for account_id in (
                item.created_by_account_id, item.updated_by_account_id
            )
            if account_id is not None
        },
    )
    return [
        _view(item, companions[item.id], accounts, item.id in filled)
        for item in appointments
    ]


def appointment_view(session: Session, appointment: Appointment) -> dict:
    """One visit as `appointment_views` reads it"""
    return appointment_views(session, [appointment])[0]


def _view(
    appointment: Appointment,
    companions: list[dict],
    accounts: dict[UUID, Account],
    visit_filled: bool,
) -> dict:
    return {
        "id": str(appointment.id),
        "specialty": appointment.specialty,
        "kind": appointment.kind,
        "other_text": appointment.other_text,
        "scheduled_on": appointment.scheduled_on.isoformat(),
        "series_id": (
            str(appointment.series_id) if appointment.series_id else None
        ),
        "time_of_day": appointment.time_of_day.isoformat(timespec="minutes"),
        "place": appointment.place,
        "remote_method": appointment.remote_method,
        "reminder_lead_minutes": appointment.reminder_lead_minutes,
        "companions": companions,
        "status": appointment.status,
        "marked_missed": appointment.marked_missed,
        "visit_filled": visit_filled,
        "updated_at": appointment.updated_at.isoformat(),
        "created_by": recorder_response(
            accounts.get(appointment.created_by_account_id)
        ),
        "updated_by": recorder_response(
            accounts.get(appointment.updated_by_account_id)
        ),
    }
