from collections.abc import Iterable
from datetime import datetime
from uuid import UUID

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app.core.errors import Conflict, NotFound, ValidationFailed
from app.files.service import keep_file
from app.models import Appointment, AppointmentVisit


def _written(column):
    return func.coalesce(func.btrim(column), "") != ""


def filled_visits(
    session: Session, appointment_ids: Iterable[UUID]
) -> set[UUID]:
    """Those of the appointments whose visit paper has something in it"""
    ids = list(appointment_ids)
    if not ids:
        return set()
    return set(
        session.scalars(
            select(AppointmentVisit.appointment_id).where(
                AppointmentVisit.appointment_id.in_(ids),
                or_(
                    _written(AppointmentVisit.summary),
                    _written(AppointmentVisit.recommendations),
                    _written(AppointmentVisit.follow_up),
                    AppointmentVisit.audio_file_id.is_not(None),
                ),
            )
        )
    )


def visit_filled(session: Session, appointment_id: UUID) -> bool:
    """Whether this appointment's visit paper has something in it"""
    return appointment_id in filled_visits(session, [appointment_id])


def visit_view(visit: AppointmentVisit | None) -> dict | None:
    """The visit paper as JSON with only whether it has a voice note"""
    if visit is None:
        return None
    return {
        "appointment_id": str(visit.appointment_id),
        "summary": visit.summary,
        "recommendations": visit.recommendations,
        "follow_up": visit.follow_up,
        "has_audio": visit.audio_file_id is not None,
    }


AUDIO_TYPE = "audio/mp4"
MAX_AUDIO_BYTES = 5 * 1024 * 1024


class VisitService:
    """Store one visit paper while retaining appointment ownership"""

    def __init__(self, session: Session, now: datetime):
        self.session = session
        self.now = now

    def get(
        self, circle_id: UUID, appointment_id: UUID
    ) -> AppointmentVisit | None:
        """Read a visit after checking the circle's patient"""
        self._appointment(circle_id, appointment_id, lock=False)
        return self.session.get(AppointmentVisit, appointment_id)

    def audio_file_id(self, circle_id: UUID, appointment_id: UUID) -> UUID:
        """The file of the visit's voice note or not found"""
        visit = self.get(circle_id, appointment_id)
        if visit is None or visit.audio_file_id is None:
            raise NotFound()
        return visit.audio_file_id

    def save_text(
        self, circle_id: UUID, appointment_id: UUID, actor_id: UUID,
        summary: str | None, recommendations: str | None,
        follow_up: str | None,
    ) -> AppointmentVisit:
        """Replace the report's written fields without touching its audio"""
        self._completed(circle_id, appointment_id)
        visit = self._visit(appointment_id)
        visit.summary = self._clean(summary)
        visit.recommendations = self._clean(recommendations)
        visit.follow_up = self._clean(follow_up)
        return self._signed(visit, actor_id)

    def save_audio(
        self, circle_id: UUID, appointment_id: UUID, actor_id: UUID,
        audio: bytes,
    ) -> AppointmentVisit:
        """Replace the M4A voice note with a size-bounded recording"""
        self._completed(circle_id, appointment_id)
        if (
            not audio or len(audio) > MAX_AUDIO_BYTES
            or audio[4:8] != b"ftyp"
        ):
            raise ValidationFailed(code="appointment_invalid_audio")
        visit = self._visit(appointment_id)
        visit.audio_file_id = keep_file(self.session, audio, AUDIO_TYPE)
        return self._signed(visit, actor_id)

    def remove_audio(
        self, circle_id: UUID, appointment_id: UUID, actor_id: UUID
    ) -> AppointmentVisit:
        """Delete only the voice note and retain the written report"""
        self._completed(circle_id, appointment_id)
        visit = self._visit(appointment_id)
        visit.audio_file_id = None
        return self._signed(visit, actor_id)

    def _signed(
        self, visit: AppointmentVisit, actor_id: UUID
    ) -> AppointmentVisit:
        visit.updated_by_account_id = actor_id
        visit.updated_at = self.now
        self.session.flush()
        return visit

    def _visit(self, appointment_id: UUID) -> AppointmentVisit:
        visit = self.session.get(AppointmentVisit, appointment_id)
        if visit is None:
            visit = AppointmentVisit(
                appointment_id=appointment_id,
                updated_at=self.now,
            )
            self.session.add(visit)
        return visit

    def _completed(self, circle_id: UUID, appointment_id: UUID) -> None:
        appointment = self._appointment(circle_id, appointment_id, lock=True)
        if appointment.status != "completed":
            raise Conflict(code="appointment_visit_not_completed")

    def _appointment(
        self, circle_id: UUID, appointment_id: UUID, *, lock: bool
    ) -> Appointment:
        query = select(Appointment).where(
            Appointment.id == appointment_id,
            Appointment.care_circle_id == circle_id,
        )
        if lock:
            query = query.with_for_update(of=Appointment)
        appointment = self.session.scalar(query)
        if appointment is None:
            raise NotFound()
        return appointment

    @staticmethod
    def _clean(value: str | None) -> str | None:
        if value is None:
            return None
        return value.strip() or None
