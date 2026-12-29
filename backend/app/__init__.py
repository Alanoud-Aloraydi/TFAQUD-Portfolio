import logging

from flask import Flask

from app.auth.otp_store import OtpStore
from app.auth.sessions import SessionStore
from app.care.authz import CircleAccess
from app.core.clock import SystemClock
from app.config import load_config
from app.core.database import initialize_database
from app.core.background import install_minute_scan
from app.files import Bucket, create_bucket
from app.factory import (
    Stores,
    choose_stores,
    register_commands,
    register_endpoints,
    register_services,
)
from app.mail import EmailSender, create_email_sender
from app.push import PushSender, create_push_sender
from app.push.scheduled import run_tick
from app.users.store import UserStore


def create_app(
    env_name: str | None = None,
    overrides: dict | None = None,
    *,
    clock=None,
    email_sender: EmailSender | None = None,
    session_store: SessionStore | None = None,
    otp_store: OtpStore | None = None,
    user_store: UserStore | None = None,
    circle_access: CircleAccess | None = None,
    push_sender: PushSender | None = None,
    bucket: Bucket | None = None,
) -> Flask:
    app = Flask(__name__, static_folder=None)
    app.config.update(load_config(env_name, overrides))
    if app.config["APP_ENV"] != "testing":
        logging.basicConfig(
            level=logging.INFO,
            format="%(asctime)s %(levelname)s %(name)s: %(message)s",
        )
    clock = clock or SystemClock()
    database = initialize_database(app)
    stores = choose_stores(
        app,
        Stores(session_store, otp_store, user_store, circle_access),
        database,
    )
    register_services(
        app,
        stores,
        clock=clock,
        email_sender=email_sender or create_email_sender(app.config),
        push_sender=push_sender or create_push_sender(app.config),
        bucket=bucket or create_bucket(app.config, clock),
        database=database,
    )
    register_endpoints(app)
    register_commands(app, database)
    install_minute_scan(app, database, run_tick)
    return app
