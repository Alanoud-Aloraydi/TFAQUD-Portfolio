from contextlib import contextmanager
from datetime import datetime
from uuid import UUID

from sqlalchemy.orm import Session

from app.auth.decorators import current_account_id
from app.core.database import require_database, transaction
from app.core.errors import Forbidden, NotFound
from app.core.extensions import get_clock
from app.models import Account
from app.users.accounts import find_account


class Work:
    """What one request needs: its transaction the time and who is asking"""

    def __init__(self, session: Session, now: datetime, actor: UUID):
        self.session = session
        self.now = now
        self.actor = actor

    @property
    def account(self) -> Account:
        """The account that is asking"""
        return find_account(self.session, self.actor)


@contextmanager
def care_work(*, hide_forbidden: str | None = None):
    """Run one request's database work in one transaction"""
    require_database()
    with transaction() as session:
        try:
            yield Work(session, get_clock().now(), current_account_id())
        except Forbidden as exc:
            if hide_forbidden is None:
                raise
            raise NotFound(hide_forbidden) from exc
