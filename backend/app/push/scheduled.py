import logging
from datetime import datetime, timedelta

from sqlalchemy import delete, func, select

from app.core.database import transaction
from app.files.service import tidy_files
from app.medications.doses import doses_kept_from, first_kept_day
from app.models import (
    AccountSession,
    CareCircle,
    CareCircleInvitation,
    CareCircleRequest,
    MedicationDoseRecord,
    MedicationExtraDose,
    NotificationLog,
    OtpRequest,
    PushOutbox,
    TaskSnooze,
)
from app.push.missed import scan_appointments, scan_doses, scan_measurements
from app.push.reminders import scan_reminders
from app.push.due_snoozes import send_due_snoozes
from app.push.outbox import KEPT as OUTBOX_KEPT, send_waiting


log = logging.getLogger(__name__)

OTP_KEPT = timedelta(days=30)
LOG_KEPT = timedelta(days=14)
SIGNED_OUT_KEPT = timedelta(days=30)
SNOOZE_KEPT = timedelta(days=2)
DEAD_END_KEPT = timedelta(days=30)


def purge_old_rows(now: datetime) -> None:
    invitation, request = CareCircleInvitation, CareCircleRequest
    old = now - DEAD_END_KEPT
    with transaction() as session:
        for statement in (
            delete(OtpRequest).where(OtpRequest.created_at < now - OTP_KEPT),
            delete(NotificationLog).where(
                NotificationLog.sent_at < now - LOG_KEPT
            ),
            delete(PushOutbox).where(
                PushOutbox.created_at < now - OUTBOX_KEPT
            ),
            delete(AccountSession).where(
                AccountSession.revoked_at < now - SIGNED_OUT_KEPT
            ),
            delete(TaskSnooze).where(
                TaskSnooze.remind_at < now - SNOOZE_KEPT,
                TaskSnooze.scheduled_on < (now - SNOOZE_KEPT).date(),
            ),
            delete(invitation).where(
                invitation.status.in_(["declined", "cancelled"]),
                func.coalesce(invitation.responded_at,
                              invitation.last_sent_at) < old,
            ),
            delete(request).where(
                request.status.in_(["declined", "cancelled", "superseded"]),
                func.coalesce(request.responded_at, request.created_at) < old,
            ),
            delete(MedicationDoseRecord).where(
                MedicationDoseRecord.scheduled_on < first_kept_day(now)
            ),
            delete(MedicationExtraDose).where(
                MedicationExtraDose.taken_at < doses_kept_from(now)
            ),
        ):
            session.execute(statement)


def run_tick(now: datetime, ahead: timedelta = timedelta(0)) -> None:
    try:
        send_due_snoozes(now)
    except Exception:  # noqa: BLE001 - the scan must still run
        log.warning("Tasks put off were not reminded.", exc_info=True)
    try:
        send_waiting()
    except Exception:  # noqa: BLE001 - the scan must still run
        log.warning("Waiting pushes were not sent.", exc_info=True)
    try:
        purge_old_rows(now)
    except Exception:  # noqa: BLE001 - the scan must still run
        log.warning("Purging old rows failed.", exc_info=True)
    try:
        tidy_files()
    except Exception:  # noqa: BLE001 - the scan must still run
        log.warning("Files were not tidied.", exc_info=True)
    with transaction() as session:
        circle_ids = list(session.scalars(select(CareCircle.id)))
    for circle_id in circle_ids:
        try:
            scan_reminders(circle_id, now, ahead)
        except Exception:  # noqa: BLE001 - the missed tasks must still go
            log.warning("Reminders failed for a circle.", exc_info=True)
        try:
            scan_doses(circle_id, now)
            scan_measurements(circle_id, now)
            scan_appointments(circle_id, now)
        except Exception:  # noqa: BLE001 - one circle must not stop the rest
            log.warning(
                "Scheduled scan failed for a circle.", exc_info=True
            )
