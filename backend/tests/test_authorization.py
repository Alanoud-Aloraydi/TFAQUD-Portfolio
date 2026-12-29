from types import SimpleNamespace
from unittest.mock import Mock
from uuid import uuid4

import pytest

from app.care.authz import CircleRole, current_circle_role, require_circle_role
from app.core.errors import NotFound
from app.photos.queries import writable_portrait
from tests.conftest import bearer


@pytest.fixture
def circle_app(app):
    @app.get("/test/circles/<circle_id>/today")
    @require_circle_role(CircleRole.MANAGER)
    def today(circle_id):
        return {"circle_id": circle_id, "role": current_circle_role().value}

    @app.get("/test/circles/<circle_id>/anyone")
    @require_circle_role()
    def anyone(circle_id):
        return {"role": current_circle_role().value}

    return app


@pytest.fixture
def circle_client(circle_app):
    return circle_app.test_client()


def test_member_with_an_allowed_role_gets_in(
    circle_client, circle_access, signed_in, signed_in_account
):
    circle_access.grant(signed_in_account.id, "circle-A", CircleRole.MANAGER)

    response = circle_client.get(
        "/test/circles/circle-A/today", headers=bearer(signed_in.access_token)
    )

    assert response.status_code == 200
    assert response.get_json() == {"circle_id": "circle-A", "role": "manager"}


def test_member_with_a_role_that_is_not_allowed_is_refused(
    circle_client, circle_access, signed_in, signed_in_account
):
    circle_access.grant(
        signed_in_account.id, "circle-A", CircleRole.SIMPLIFIED_PATIENT
    )

    response = circle_client.get(
        "/test/circles/circle-A/today", headers=bearer(signed_in.access_token)
    )

    assert response.status_code == 403
    assert response.get_json()["error"]["code"] == "forbidden"


def test_role_in_one_circle_gives_nothing_in_another(
    circle_client, circle_access, signed_in, signed_in_account
):
    circle_access.grant(signed_in_account.id, "circle-A", CircleRole.MANAGER)

    response = circle_client.get(
        "/test/circles/circle-B/today", headers=bearer(signed_in.access_token)
    )

    assert response.status_code == 403


def test_a_different_role_in_each_circle_is_respected(
    circle_client, circle_access, signed_in, signed_in_account
):
    circle_access.grant(signed_in_account.id, "circle-A", CircleRole.MANAGER)
    circle_access.grant(
        signed_in_account.id, "circle-B", CircleRole.SIMPLIFIED_PATIENT
    )
    headers = bearer(signed_in.access_token)

    def status(path):
        return circle_client.get(path, headers=headers).status_code

    assert status("/test/circles/circle-A/today") == 200
    assert status("/test/circles/circle-B/today") == 403
    assert status("/test/circles/circle-B/anyone") == 200


def test_non_member_and_unknown_circle_get_the_same_answer(
    circle_client, circle_access, signed_in
):
    circle_access.grant("someone-else", "circle-A", CircleRole.MANAGER)
    headers = bearer(signed_in.access_token)

    real_but_not_member = circle_client.get(
        "/test/circles/circle-A/today", headers=headers
    )
    does_not_exist = circle_client.get(
        "/test/circles/no-such-circle/today", headers=headers
    )

    assert real_but_not_member.status_code == does_not_exist.status_code == 403
    member_error = real_but_not_member.get_json()["error"]
    unknown_error = does_not_exist.get_json()["error"]
    assert member_error["code"] == unknown_error["code"]
    assert member_error["message"] == unknown_error["message"]


def test_no_roles_listed_accepts_any_member(
    circle_client, circle_access, signed_in, signed_in_account
):
    circle_access.grant(
        signed_in_account.id, "circle-A", CircleRole.SIMPLIFIED_PATIENT
    )

    response = circle_client.get(
        "/test/circles/circle-A/anyone", headers=bearer(signed_in.access_token)
    )

    assert response.status_code == 200


def test_not_signed_in_is_401_not_403(circle_client, circle_access):
    circle_access.grant("user-1", "circle-A", CircleRole.MANAGER)

    response = circle_client.get("/test/circles/circle-A/today")

    assert response.status_code == 401


def test_signed_out_user_is_refused_even_if_still_a_member(
    circle_client, circle_access, signed_in, sessions, signed_in_account
):
    circle_access.grant(signed_in_account.id, "circle-A", CircleRole.MANAGER)
    sessions.sign_out(signed_in.session_id)

    response = circle_client.get(
        "/test/circles/circle-A/today", headers=bearer(signed_in.access_token)
    )

    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "session_revoked"


def test_default_circle_access_refuses_everyone():
    from app import create_app

    app = create_app("testing")
    session = app.extensions["session_service"].create_session("user-1")

    @app.get("/test/circles/<circle_id>/today")
    @require_circle_role()
    def today(circle_id):
        return {}

    response = app.test_client().get(
        "/test/circles/circle-A/today", headers=bearer(session.access_token)
    )

    assert response.status_code == 403


def session_with(patient):
    """A session that finds this patient's circle."""
    session = Mock()
    session.scalar.return_value = patient
    session.get.return_value = patient
    return session


def test_manager_edits_the_portrait_of_an_offline_patient():
    patient = SimpleNamespace(id=uuid4(), account_id=None)

    assert writable_portrait(
        session_with(patient), patient.id, uuid4(), CircleRole.MANAGER
    ) == ("patient", patient.id)


@pytest.mark.parametrize(
    "role, has_account",
    [(CircleRole.MANAGER, True), (CircleRole.MEMBER, False)],
)
def test_nobody_else_edits_a_patient_portrait(role, has_account):
    patient = SimpleNamespace(
        id=uuid4(), account_id=uuid4() if has_account else None
    )

    with pytest.raises(NotFound):
        writable_portrait(session_with(patient), patient.id, uuid4(), role)


@pytest.mark.parametrize(
    "role", [CircleRole.MANAGER, CircleRole.SIMPLIFIED_PATIENT]
)
def test_linked_patient_can_edit_own_portrait(role):
    viewer = uuid4()
    patient = SimpleNamespace(id=uuid4(), account_id=viewer)

    assert writable_portrait(
        session_with(patient), patient.id, viewer, role
    ) == ("account", viewer)
