import pytest

from tests.conftest import bearer, code_sent_to

EMAIL = "noura@example.com"
OTHER_EMAIL = "sara@example.com"

URL = "/api/v1/accounts/me/profile"
NAMES = {"first_name": "Leen", "last_name": "Algraawi", "display_name": "Leen"}

ARABIC_FIRST = "".join(chr(code) for code in (0x0644, 0x064A, 0x0646))
ARABIC_LAST = "".join(
    chr(code)
    for code in (0x0627, 0x0644, 0x063A, 0x0631, 0x0627, 0x0648, 0x064A)
)


def sign_in(client, mail, email=EMAIL):
    requested = client.post(
        "/api/v1/auth/request-code", json={"login": email}
    )
    vid = requested.get_json()["verification_id"]
    code = code_sent_to(mail, email)
    response = client.post(
        "/api/v1/auth/verify-code", json={"verification_id": vid, "code": code}
    )
    assert response.status_code == 200
    return response.get_json()


def save(client, token, body):
    return client.put(URL, json=body, headers=bearer(token))


def error_of(response, status, code):
    assert response.status_code == status, response.get_json()
    error = response.get_json()["error"]
    assert error["code"] == code
    return error


def test_the_profile_needs_a_signed_in_user(client):
    response = client.put(URL, json=NAMES)

    error_of(response, 401, "missing_token")


def test_saving_the_profile_returns_the_user_with_a_complete_profile(
    client, mail
):
    session = sign_in(client, mail)

    response = save(client, session["access_token"], NAMES)

    assert response.status_code == 200
    user = response.get_json()["account"]
    assert user["id"] == session["account"]["id"]
    assert user["email"] == EMAIL
    assert (user["first_name"], user["last_name"], user["display_name"]) == (
        "Leen",
        "Algraawi",
        "Leen",
    )
    assert user["profile_complete"] is True


def test_the_profile_is_kept_in_the_user_store(client, mail, user_store):
    session = sign_in(client, mail)

    save(client, session["access_token"], NAMES)

    stored = user_store.get(session["account"]["id"])
    assert stored.first_name == "Leen"
    assert stored.profile_complete is True


def test_arabic_names_are_accepted(client, mail):
    session = sign_in(client, mail)
    body = {
        "first_name": ARABIC_FIRST,
        "last_name": ARABIC_LAST,
        "display_name": ARABIC_FIRST,
    }

    response = save(client, session["access_token"], body)

    assert response.status_code == 200
    assert response.get_json()["account"]["first_name"] == ARABIC_FIRST


def test_spaces_around_the_names_are_removed(client, mail):
    session = sign_in(client, mail)
    body = {
        "first_name": "  Leen ",
        "last_name": " Algraawi  ",
        "display_name": " Leen ",
    }

    user = save(client, session["access_token"], body).get_json()["account"]

    assert (user["first_name"], user["last_name"], user["display_name"]) == (
        "Leen",
        "Algraawi",
        "Leen",
    )


def test_saving_again_replaces_the_names(client, mail):
    session = sign_in(client, mail)
    save(client, session["access_token"], NAMES)

    changed = {
        "first_name": "Sara",
        "last_name": "Ali",
        "display_name": "Sarah",
    }
    user = save(client, session["access_token"], changed).get_json()["account"]

    assert user["first_name"] == "Sara"
    assert user["display_name"] == "Sarah"


def test_each_user_has_their_own_profile(client, mail):
    first = sign_in(client, mail, EMAIL)
    second = sign_in(client, mail, OTHER_EMAIL)

    save(client, first["access_token"], NAMES)
    save(
        client,
        second["access_token"],
        {"first_name": "Sara", "last_name": "Ali", "display_name": "Sarah"},
    )

    for email, name in ((EMAIL, "Leen"), (OTHER_EMAIL, "Sara")):
        account = sign_in(client, mail, email)["account"]
        assert account["first_name"] == name


def test_the_names_cannot_choose_a_different_user(client, mail):
    first = sign_in(client, mail, EMAIL)
    second = sign_in(client, mail, OTHER_EMAIL)

    response = save(
        client,
        first["access_token"],
        {**NAMES, "account_id": second["account"]["id"]},
    )

    error_of(response, 422, "validation_error")
    assert sign_in(client, mail, OTHER_EMAIL)["account"]["first_name"] is None


@pytest.mark.parametrize("field", ["first_name", "last_name", "display_name"])
def test_every_name_is_required(client, mail, field):
    session = sign_in(client, mail)
    body = {k: v for k, v in NAMES.items() if k != field}

    error = error_of(
        save(client, session["access_token"], body), 422, "validation_error"
    )

    assert error["details"][0]["field"] == field


@pytest.mark.parametrize("field", ["first_name", "last_name", "display_name"])
@pytest.mark.parametrize("value", ["", "   "])
def test_a_name_cannot_be_empty_or_only_spaces(client, mail, field, value):
    session = sign_in(client, mail)

    response = save(client, session["access_token"], {**NAMES, field: value})

    error = error_of(response, 422, "validation_error")
    assert error["details"][0]["field"] == field


@pytest.mark.parametrize(
    ("field", "limit"),
    [("first_name", 50), ("last_name", 50), ("display_name", 30)],
)
def test_names_have_a_maximum_length(client, mail, field, limit):
    session = sign_in(client, mail)

    ok = save(client, session["access_token"], {**NAMES, field: "a" * limit})
    too_long = save(
        client, session["access_token"], {**NAMES, field: "a" * (limit + 1)}
    )

    assert ok.status_code == 200
    error = error_of(too_long, 422, "validation_error")
    assert error["details"][0]["field"] == field


@pytest.mark.parametrize("value", ["Leen\nAlgraawi", "Leen\tA", "Le\x00en"])
def test_a_name_is_one_line_without_control_characters(client, mail, value):
    session = sign_in(client, mail)

    response = save(
        client, session["access_token"], {**NAMES, "first_name": value}
    )

    error = error_of(response, 422, "validation_error")
    assert error["details"][0]["code"] == "invalid_name"


def test_unknown_fields_are_refused(client, mail):
    session = sign_in(client, mail)

    response = save(client, session["access_token"], {**NAMES, "age": 20})

    error_of(response, 422, "validation_error")


def test_a_signed_out_session_cannot_save_the_profile(client, mail):
    session = sign_in(client, mail)
    token = session["access_token"]
    signed_out = client.post("/api/v1/auth/sign-out", headers=bearer(token))
    assert signed_out.status_code == 204

    response = save(client, token, NAMES)

    error_of(response, 401, "session_revoked")


def test_a_token_of_a_user_that_does_not_exist_gets_a_clear_answer(
    client, sessions
):
    ghost = sessions.create_session("a-user-that-was-never-created")

    response = save(client, ghost.access_token, NAMES)

    error_of(response, 404, "user_not_found")


def test_onboarding_sends_the_birth_date_and_city(client, mail):
    session = sign_in(client, mail)

    response = save(
        client,
        session["access_token"],
        {**NAMES, "birth_date": "1990-03-04", "city": "Riyadh"},
    )

    assert response.status_code == 200
    user = response.get_json()["account"]
    assert (user["birth_date"], user["city"]) == ("1990-03-04", "Riyadh")


def test_the_names_alone_keep_the_saved_birth_date_and_city(client, mail):
    session = sign_in(client, mail)
    token = session["access_token"]
    save(
        client,
        token,
        {**NAMES, "birth_date": "1990-03-04", "city": "Riyadh"},
    )

    response = save(client, token, NAMES)

    user = response.get_json()["account"]
    assert (user["birth_date"], user["city"]) == ("1990-03-04", "Riyadh")


@pytest.mark.parametrize(
    "change, code",
    [
        ({"birth_date": "2999-01-01"}, "invalid_birth_date"),
        ({"birth_date": "04/03/1990"}, "validation_error"),
        ({"city": "   "}, "validation_error"),
        ({"city": "Riyadh", "time_zone": "Mars/Base"}, "invalid_time_zone"),
        ({"time_zone": "Asia/Riyadh"}, "validation_error"),
    ],
)
def test_a_wrong_birth_date_or_city_is_refused(client, mail, change, code):
    session = sign_in(client, mail)

    response = save(client, session["access_token"], {**NAMES, **change})

    error_of(response, 422, code)


def test_a_day_that_is_already_today_somewhere_is_accepted(
    client, mail, clock
):
    token = sign_in(client, mail)["access_token"]

    def saved(day):
        return save(
            client, token, {**NAMES, "birth_date": day, "city": "Riyadh"}
        )

    assert saved("2011-10-16").status_code == 200
    error_of(saved("2011-10-17"), 422, "too_young")
    error_of(saved("2026-10-17"), 422, "invalid_birth_date")


def test_the_username_and_the_phone_number_are_saved(client, mail):
    token = sign_in(client, mail)["access_token"]
    body = {**NAMES, "username": "Leen.1", "phone_number": "+966501234567"}

    account = save(client, token, body).get_json()["account"]
    assert account["username"] == "leen.1"
    assert account["phone_number"] == "+966501234567"

    kept = save(client, token, NAMES).get_json()["account"]
    assert kept["username"] == "leen.1"
    assert kept["phone_number"] == "+966501234567"

    gone = save(client, token, {**NAMES, "phone_number": None}).get_json()
    assert gone["account"]["phone_number"] is None


def test_a_username_of_someone_else_is_refused(client, mail):
    first = sign_in(client, mail)["access_token"]
    second = sign_in(client, mail, OTHER_EMAIL)["access_token"]
    save(client, first, {**NAMES, "username": "leen"})

    refused = save(client, second, {**NAMES, "username": "LEEN"})

    error_of(refused, 409, "username_taken")


@pytest.mark.parametrize("username", ["le", "1leen", "le en", "لين", "l" * 21])
def test_a_wrong_username_is_refused(client, mail, username):
    token = sign_in(client, mail)["access_token"]

    refused = save(client, token, {**NAMES, "username": username})

    error = error_of(refused, 422, "validation_error")
    assert error["details"][0]["code"] == "invalid_username"


def test_agreeing_to_the_policy_the_person_read(client, mail):
    session = sign_in(client, mail)
    token, account = session["access_token"], session["account"]
    assert account["policy_accepted"] is False
    url = "/api/v1/accounts/me/policy"

    old = client.post(url, json={"version": "2020-01-01"},
                      headers=bearer(token))
    error_of(old, 409, "policy_changed")
    agreed = client.post(url, json={"version": account["policy_version"]},
                         headers=bearer(token))

    assert agreed.get_json()["account"]["policy_accepted"] is True
