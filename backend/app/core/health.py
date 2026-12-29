from functools import lru_cache
from pathlib import Path

from alembic.script import ScriptDirectory
from flask import Blueprint, jsonify
from sqlalchemy import inspect, text

from app.core.database import db, has_database
from app.core.errors import ServiceUnavailable

bp = Blueprint("health", __name__, url_prefix="/api/v1")

_MIGRATIONS = Path(__file__).resolve().parents[2] / "migrations"


@lru_cache(maxsize=1)
def expected_revision() -> str:
    """The newest migration in the code"""
    return ScriptDirectory(str(_MIGRATIONS)).get_current_head()


@lru_cache(maxsize=1)
def _older_revisions() -> frozenset[str]:
    script = ScriptDirectory(str(_MIGRATIONS))
    known = {revision.revision for revision in script.walk_revisions()}
    return frozenset(known - {expected_revision()})


def _database_revision() -> str | None:
    connection = db.session.connection()
    if not inspect(connection).has_table("alembic_version"):
        return None
    return connection.execute(
        text("SELECT version_num FROM alembic_version")
    ).scalar()


@bp.get("/health")
def health():
    """Check PostgreSQL when configured; fake-only tests remain offline"""
    if has_database():
        db.session.execute(text("SELECT 1"))
        revision = _database_revision()
        # A newer one is of the next version being deployed
        if revision is None or revision in _older_revisions():
            raise ServiceUnavailable(
                "The database tables are missing or out of date. "
                "Run: flask --app wsgi db upgrade",
                code="database_not_migrated",
            )
    return jsonify(status="ok")
