import click
from flask import current_app
from flask.cli import with_appcontext

from app.core.background import keep_awake
from app.core.database import has_database
from app.core.extensions import get_clock
from app.push.scheduled import run_tick


@click.command("tick")
@with_appcontext
def tick_command() -> None:
    if not has_database():
        raise click.ClickException("The scan needs the database.")
    keep_awake(current_app.config.get("KEEP_AWAKE_URL"))
    current_app.config["BACKGROUND_INLINE"] = True
    run_tick(get_clock().now())
    click.echo("Scan done.")
