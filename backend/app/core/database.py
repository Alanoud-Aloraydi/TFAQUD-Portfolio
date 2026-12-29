from contextlib import contextmanager

from flask import current_app
from flask_migrate import Migrate
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy import MetaData
from sqlalchemy.orm import DeclarativeBase

from app.core.errors import ServiceUnavailable


class Base(DeclarativeBase):
    """Use stable constraint names for migrations and error reporting"""

    metadata = MetaData(
        naming_convention={
            "ix": "ix_%(table_name)s_%(column_0_name)s",
            "uq": "uq_%(table_name)s_%(column_0_name)s",
            "ck": "ck_%(table_name)s_%(constraint_name)s",
            "fk": (
                "fk_%(table_name)s_%(column_0_name)s_"
                "%(referred_table_name)s"
            ),
            "pk": "pk_%(table_name)s",
        }
    )


db = SQLAlchemy(model_class=Base)
migrate = Migrate(compare_type=True)


@contextmanager
def transaction():
    """Join the caller's transaction or own one store operation"""
    session = db.session()
    if session.in_transaction():
        yield session
    else:
        with session.begin():
            yield session


def has_database() -> bool:
    """Say whether the app runs with a database"""
    return "sqlalchemy" in current_app.extensions


def require_database() -> None:
    """Refuse the request when the app runs without a database"""
    if not has_database():
        raise ServiceUnavailable()


def initialize_database(app) -> bool:
    """Initialize configured PostgreSQL; unit-test fakes need no database"""
    if not app.config.get("SQLALCHEMY_DATABASE_URI"):
        return False
    db.init_app(app)
    migrate.init_app(app, db)
    return True
