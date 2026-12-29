import logging
from datetime import datetime, timedelta

from sqlalchemy import or_, update

from app.core import metrics
from app.core.database import transaction
from app.core.extensions import get_clock
from app.models import Account, TaskSnooze
from app.push.audience import circle_patient, read_audience
from app.push.claims import LEASE, SnoozeClaim, send_claimed
from app.push.notify import Push, dose_target, measurement_target
from app.push.sender import PushMessage
from app.push.time_texts import minutes_text
from app.snoozes.tasks import Task, find_task

log = logging.getLogger(__name__)


_MEASURED = {"glucose": "سكر الدم", "blood_pressure": "ضغط الدم"}


def snooze_message(row, task: Task, by_name: str | None) -> PushMessage:
    after = minutes_text(row.minutes)
    by = f" بواسطة {by_name}" if by_name else ""
    circle, day = row.care_circle_id, row.scheduled_on
    if row.task == "dose":
        return PushMessage(
            "حان موعد الجرعة المؤجّلة",
            f"جرعة {task.subject} تأجّلت {after}{by}",
            "dose_snoozed",
            dose_target(circle, row.task_id, day),
        )
    wall_time = row.time_of_day.strftime("%H:%M")
    return PushMessage(
        "حان موعد القياس المؤجّل",
        f"قياس {_MEASURED[task.subject]} تأجّل {after}{by}",
        "measurement_snoozed",
        measurement_target(circle, row.task_id, day, wall_time),
    )


_TOO_LATE = timedelta(hours=2)


def remind_due_now() -> None:
    """The timer's job: remind of every task whose new time has come"""
    send_due_snoozes(get_clock().now())


def send_due_snoozes(now: datetime) -> None:
    with transaction() as session:
        claimed = list(
            session.execute(
                update(TaskSnooze)
                .where(
                    TaskSnooze.notified_at.is_(None),
                    TaskSnooze.remind_at <= now,
                    or_(
                        TaskSnooze.retry_at.is_(None),
                        TaskSnooze.retry_at <= now,
                    ),
                )
                .values(retry_at=now + LEASE, tries=TaskSnooze.tries + 1)
                .returning(
                    TaskSnooze.id,
                    TaskSnooze.care_circle_id,
                    TaskSnooze.task,
                    TaskSnooze.task_id,
                    TaskSnooze.scheduled_on,
                    TaskSnooze.time_of_day,
                    TaskSnooze.minutes,
                    TaskSnooze.remind_at,
                    TaskSnooze.snoozed_by_account_id,
                )
            )
        )
    for row in claimed:
        claim = SnoozeClaim(row.id, row.remind_at)
        try:
            late = now - row.remind_at > _TOO_LATE
            send_claimed(claim, [] if late else _pushes(row, now))
        except Exception:  # noqa: BLE001 - one task must not stop the rest
            log.warning("A task put off was not reminded.", exc_info=True)


def _pushes(row, now: datetime) -> list[Push]:
    """The reminder as the task is now; none once it is answered"""
    with transaction() as session:
        patient = circle_patient(session, row.care_circle_id)
        if patient is None:
            return []
        task = find_task(
            session,
            now,
            row.care_circle_id,
            row.task,
            row.task_id,
            row.scheduled_on,
            row.time_of_day,
        )
        if task is None or task.answered:
            return []
        recipients = set(read_audience(session, patient).names)
        recipients.discard(row.snoozed_by_account_id)
        by = (
            session.get(Account, row.snoozed_by_account_id)
            if row.snoozed_by_account_id
            else None
        )
        by_name = by.display_name if by is not None else None
    if not recipients:
        return []
    metrics.increment(f"snooze.{row.task}_due")
    return [Push(tuple(recipients), snooze_message(row, task, by_name))]
