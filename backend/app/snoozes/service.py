from datetime import datetime, time, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session

from app.core.errors import Conflict, NotFound
from app.models import TaskSnooze
from app.snoozes.inputs import SnoozeRequest
from app.snoozes.tasks import find_task


class SnoozeService:
    """Puts a dose or a reading time of a circle off for everyone in it"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def snooze(
        self, circle_id: UUID, actor_id: UUID, body: SnoozeRequest
    ) -> TaskSnooze:
        wall_time = self._unanswered_task(circle_id, body)
        remind_at = self.now + timedelta(minutes=body.minutes)
        values = {
            "care_circle_id": circle_id,
            "minutes": body.minutes,
            "remind_at": remind_at,
            "snoozed_by_account_id": actor_id,
            "notified_at": None,
            "retry_at": None,
            "tries": 0,
        }
        statement = insert(TaskSnooze).values(
            task=body.task,
            task_id=body.task_id,
            scheduled_on=body.scheduled_on,
            time_of_day=wall_time,
            **values,
        )
        self.session.execute(
            statement.on_conflict_do_update(
                constraint="uq_task_snooze_task", set_=values
            )
        )
        return self.session.scalars(
            select(TaskSnooze)
            .where(
                TaskSnooze.task == body.task,
                TaskSnooze.task_id == body.task_id,
                TaskSnooze.scheduled_on == body.scheduled_on,
                TaskSnooze.time_of_day == wall_time,
            )
            .execution_options(populate_existing=True)
        ).one()

    def _unanswered_task(self, circle_id: UUID, body: SnoozeRequest) -> time:
        task = find_task(
            self.session,
            self.now,
            circle_id,
            body.task,
            body.task_id,
            body.scheduled_on,
            body.time_of_day,
        )
        if task is None:
            raise NotFound("The task does not exist.")
        if task.answered:
            raise Conflict(code="task_already_recorded")
        return task.time_of_day
