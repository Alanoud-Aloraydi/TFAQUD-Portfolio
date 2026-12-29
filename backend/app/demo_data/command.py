from datetime import datetime

import click
from flask import current_app
from flask.cli import with_appcontext
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.care.deletion import AccountDeletion
from app.core.database import transaction
from app.demo_data.builder import DemoBuilder
from app.demo_data.family import DemoStory
from app.demo_data.people import DEMO_EMAILS
from app.demo_data.story import DEMO_ZONE, Summary
from app.core.extensions import get_clock
from app.models import Account, CareCircle, CareCircleManager


def remove_demo_accounts(session: Session, now: datetime) -> int:
    """Delete the demo accounts as the app deletes an account"""
    accounts = session.scalars(
        select(Account)
        .where(Account.email.in_(DEMO_EMAILS))
        .order_by(Account.email)
    ).all()
    demo_ids = {account.id for account in accounts}
    managed = session.scalars(
        select(CareCircle).where(
            CareCircle.id.in_(
                select(CareCircleManager.care_circle_id).where(
                    CareCircleManager.account_id.in_(demo_ids)
                )
            )
        )
    ).all()
    for circle in managed:
        managers = set(
            session.scalars(
                select(CareCircleManager.account_id).where(
                    CareCircleManager.care_circle_id == circle.id
                )
            )
        )
        if managers <= demo_ids:
            session.delete(circle)
    session.flush()
    deletion = AccountDeletion(session)
    for account in accounts:
        deletion.delete_account(
            account.id,
            patient_choice="delete",
            delete_last_managed_circles=True,
        )
    session.flush()
    return len(accounts)


def demo_allowed(config) -> bool:
    return config["APP_ENV"] != "production" and (
        config.get("EMAIL_BACKEND") == "fake"
        or config.get("DEMO_SIGN_IN_CODE") is not None
    )


def rebuild_demo(now: datetime, *, reset: bool) -> tuple[bool, Summary]:
    """Make the demo story at `now`; with `reset` delete it first"""
    now = now.astimezone(DEMO_ZONE)
    with transaction() as session:
        exists = session.scalar(
            select(Account.id).where(Account.email.in_(DEMO_EMAILS))
        )
        if exists and not reset:
            raise LookupError("The demo data is already there.")
        removed = remove_demo_accounts(session, now) > 0 if reset else False
        summary = DemoStory(DemoBuilder(session, now)).build()
    return removed, summary


@click.command("demo-data")
@click.option(
    "--reset",
    is_flag=True,
    help="Delete the demo accounts and their circles first.",
)
@click.option(
    "--if-missing",
    is_flag=True,
    help="Do nothing when the demo data is already there.",
)
@with_appcontext
def demo_data_command(reset: bool, if_missing: bool) -> None:
    """Fill the local database with demo circles medicines and doses"""
    config = current_app.config
    if config["APP_ENV"] == "production":
        raise click.ClickException("Demo data is never made in production.")
    if not demo_allowed(config):
        if if_missing:
            click.echo(
                "The demo data is skipped: real email is on, the demo emails "
                "are made up, and DEMO_SIGN_IN_CODE is not set."
            )
            return
        raise click.ClickException(
            "The demo emails are made up, so they must not get a real email. "
            "Set EMAIL_BACKEND=fake or DEMO_SIGN_IN_CODE, restart the server, "
            "and run this again."
        )
    try:
        removed, summary = rebuild_demo(get_clock().now(), reset=reset)
    except LookupError:
        if if_missing:
            click.echo("The demo data is already there.")
            return
        raise click.ClickException(
            "The demo data is already there. Run with --reset to make it "
            "fresh."
        ) from None
    if removed:
        click.echo("The old demo data was deleted.")
    click.echo("Demo data is ready.")
    click.echo(f"  Circles: {', '.join(summary.circles)}")
    click.echo(
        f"  Medicines: {summary.plans} ({summary.revisions} changes)"
    )
    click.echo(
        f"  Doses: {summary.taken} taken, {summary.skipped} skipped, "
        f"{summary.open_doses} due now, the rest missed or to come"
    )
    click.echo(
        "Sign in with demo_lina (detailed mode) or demo_khaled (simplified "
        "mode). The code is DEMO_SIGN_IN_CODE when it is set, else in the "
        "server log (FAKE EMAIL)."
    )
