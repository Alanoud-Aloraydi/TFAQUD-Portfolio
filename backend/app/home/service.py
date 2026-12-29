from uuid import UUID

from app.care.leader import access_by_circle
from app.core.cities import find_city
from app.core.database import require_database, transaction
from app.core.errors import Unauthorized
from app.home.queries import circle_item, circle_rows
from app.users.accounts import avatar_code_of


def home_view(user) -> dict:
    """The account and its circles as the home screen reads them"""
    if user is None:
        raise Unauthorized(code="session_revoked")
    account_id = UUID(user.id)
    city = find_city(user.city)
    return {
        "account": {
            "id": user.id,
            "display_name": user.display_name,
            "profile_complete": user.profile_complete,
            "avatar_code": avatar_code_of(account_id),
            "latitude": city and city.latitude,
            "longitude": city and city.longitude,
        },
        "care_circles": (
            circles_of(account_id) if user.profile_complete else []
        ),
    }


def circles_of(account_id: UUID) -> list[dict]:
    """Return the account's circles sorted by the name it reads"""
    require_database()
    with transaction() as session:
        access = access_by_circle(session, account_id)
        circles = [
            circle_item(row, account_id, access)
            for row in circle_rows(session, account_id)
        ]
    return sorted(circles, key=lambda c: (c["name"], c["id"]))
