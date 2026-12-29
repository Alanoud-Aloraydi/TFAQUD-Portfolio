from flask import Blueprint, render_template

from app.legal.policy import UPDATED

bp = Blueprint("legal", __name__, template_folder="templates")

EMAIL = "tafaqod.app@gmail.com"


def _page(name: str) -> str:
    return render_template(
        f"legal/{name}.html",
        updated=UPDATED,
        email=EMAIL,
    )


@bp.get("/privacy")
def privacy():
    return _page("privacy")


@bp.get("/terms")
def terms():
    return _page("terms")


@bp.get("/delete-account")
def delete_account():
    return _page("delete_account")


@bp.get("/support")
def support():
    return _page("support")
