from collections.abc import Collection
from dataclasses import dataclass
from datetime import datetime

import click
from flask import current_app
from flask.cli import with_appcontext
from sqlalchemy import and_, delete, func, or_, select
from sqlalchemy.orm import Session

from app.care.deletion import AccountDeletion
from app.core.database import transaction
from app.core.extensions import get_clock
from app.core.logins import login
from app.models import (
    Account,
    CareCircle,
    CareCircleInvitation,
    CareCircleManager,
    CareCircleRequest,
    OtpRequest,
)


@dataclass(frozen=True)
class KeepPlan:
    """The kept emails and usernames and what goes"""

    keep: frozenset[str]
    kept: list[Account]
    missing: list[str]
    accounts: list[Account]
    circles: list[CareCircle]
    invitations: int
    requests: int
    sign_ins: int


def _names(keep: Collection[str], kept: list[Account]) -> set[str]:
    """Every email and username of the kept people"""
    names = {name for person in kept for name in _own_names(person)}
    return names.union(keep)


def _own_names(person: Account) -> set[str]:
    return {name for name in (person.email, person.username) if name}


def _to_others(row_type, keep, kept):
    """The invitations or requests for nobody of the kept"""
    return and_(
        row_type.addressee.not_in(_names(keep, kept)),
        or_(
            row_type.addressee_account_id.is_(None),
            row_type.addressee_account_id.not_in(
                [person.id for person in kept]
            ),
        ),
    )


def keep_plan(session: Session, keep: Collection[str]) -> KeepPlan:
    """Find what goes when only the accounts of `keep` stay"""
    keep = frozenset(keep)
    everyone = session.scalars(
        select(Account).order_by(Account.email, Account.id)
    ).all()
    kept = [person for person in everyone if _own_names(person) & keep]
    others = [person for person in everyone if person not in kept]
    other_ids = [person.id for person in others]
    circles = session.scalars(
        select(CareCircle)
        .where(
            or_(
                CareCircle.account_id.in_(other_ids),
                CareCircle.id.in_(
                    select(CareCircleManager.care_circle_id).where(
                        CareCircleManager.account_id.in_(other_ids)
                    )
                ),
            )
        )
        .order_by(CareCircle.first_name, CareCircle.id)
    ).all()
    found = {name for person in kept for name in _own_names(person)}
    return KeepPlan(
        keep=keep,
        kept=kept,
        missing=sorted(keep - found),
        accounts=others,
        circles=list(circles),
        invitations=_count(
            session,
            CareCircleInvitation,
            _to_others(CareCircleInvitation, keep, kept),
        ),
        requests=_count(
            session,
            CareCircleRequest,
            or_(
                _to_others(CareCircleRequest, keep, kept),
                CareCircleRequest.requested_by_account_id.in_(other_ids),
            ),
        ),
        sign_ins=_count(
            session, OtpRequest, OtpRequest.email.not_in(_names(keep, kept))
        ),
    )


def _count(session: Session, model, condition) -> int:
    return session.scalar(
        select(func.count()).select_from(model).where(condition)
    )


def plan_lines(plan: KeepPlan) -> list[str]:
    """The kept accounts then everything that goes one line each"""
    lines = [f"Kept ({len(plan.keep)}):"]
    lines += [f"  {_person(person)}" for person in plan.kept]
    lines += [f"  {name}  (no account yet)" for name in plan.missing]
    lines.append(f"Accounts to delete ({len(plan.accounts)}):")
    lines += [f"  {_person(person)}" for person in plan.accounts]
    lines.append(f"Circles to delete, whole ({len(plan.circles)}):")
    lines += [f"  {_circle(circle)}" for circle in plan.circles]
    lines += [
        f"Invitations to other people: {plan.invitations}",
        f"Circle requests to or from other people: {plan.requests}",
        f"Sign-in codes of other people: {plan.sign_ins}",
    ]
    return lines


def _person(person: Account) -> str:
    name = " ".join(
        part for part in (person.first_name, person.last_name) if part
    )
    known = person.email or person.phone_number
    return f"{known}  {name or '(no name yet)'}"


def _circle(circle: CareCircle) -> str:
    patient = " ".join(
        part for part in (circle.first_name, circle.last_name) if part
    )
    return circle.name or patient or "(the patient's own circle)"


def apply_keep_plan(session: Session, plan: KeepPlan, now: datetime) -> None:
    for circle in plan.circles:
        session.delete(circle)
    session.flush()
    other_ids = [person.id for person in plan.accounts]
    session.execute(
        delete(CareCircleInvitation).where(
            _to_others(CareCircleInvitation, plan.keep, plan.kept)
        )
    )
    session.execute(
        delete(CareCircleRequest).where(
            or_(
                _to_others(CareCircleRequest, plan.keep, plan.kept),
                CareCircleRequest.requested_by_account_id.in_(other_ids),
            )
        )
    )
    deletion = AccountDeletion(session)
    for person in plan.accounts:
        deletion.delete_account(
            person.id,
            patient_choice="delete",
            delete_last_managed_circles=True,
        )
    session.execute(
        delete(OtpRequest).where(
            OtpRequest.email.not_in(_names(plan.keep, plan.kept))
        )
    )
    session.flush()


@click.command("keep-only")
@click.argument("people", nargs=-1, required=True)
@click.option(
    "--yes",
    is_flag=True,
    help="Delete. Without it, nothing is deleted: only what would be.",
)
@with_appcontext
def keep_only_command(people: tuple[str, ...], yes: bool) -> None:
    if current_app.config["APP_ENV"] == "production":
        raise click.ClickException("keep-only never runs in production.")
    keep = _logins(people)
    with transaction() as session:
        plan = keep_plan(session, keep)
        for line in plan_lines(plan):
            click.echo(line)
        if not plan.kept:
            raise click.ClickException(
                "None of these people has an account here: nothing is "
                "deleted."
            )
        if not yes:
            click.echo("Nothing was deleted. Run it again with --yes.")
            return
        apply_keep_plan(session, plan, get_clock().now())
    click.echo(
        f"Done: {len(plan.accounts)} accounts and {len(plan.circles)} "
        "circles deleted."
    )


def _logins(people: tuple[str, ...]) -> set[str]:
    keep: set[str] = set()
    for given in people:
        for part in given.split(","):
            if not part.strip():
                continue
            name = login(part)
            if name is None:
                raise click.BadParameter(
                    f"{part.strip()!r} is not an email or a username."
                )
            keep.add(name)
    return keep
