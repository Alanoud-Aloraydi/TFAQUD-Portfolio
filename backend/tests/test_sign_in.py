from datetime import UTC, datetime

import pytest

from app import create_app
from app.core import metrics
from app.mail import EmailDeliveryError
from tests.conftest import bearer, code_sent_to

EMAIL = "noura@example.com"
OTHER_EMAIL = "sara@example.com"


def request_code(client, login=EMAIL, verification_id=None):
    body = {"login": login}
    if verification_id is not None:
        body["verification_id"] = verification_id
    return client.post("/api/v1/auth/request-code", json=body)


def verify_code(client, verification_id, code):
    return client.post(
        "/api/v1/auth/verify-code",
        json={"verification_id": verification_id, "code": code},
    )


def start(client, login=EMAIL, verification_id=None):
    response = request_code(client, login, verification_id)
    assert response.status_code == 200, response.get_json()
    return response.get_json()["verification_id"]


def last_code(mail, email=EMAIL):
    return code_sent_to(mail, email)


def wrong_code_for(real):
    return "000000" if real != "000000" else "111111"


def error_of(response, status, code):
    assert response.status_code == status, response.get_json()
    error = response.get_json()["error"]
    assert error["code"] == code
    return error


def arabic_indic(digits):
    return "".join(chr(0x0660 + int(d)) for d in digits)


def provider_is_down(mail, monkeypatch, *, rejected=False):
    def down(*args, **kwargs):
        raise EmailDeliveryError("the provider failed", rejected=rejected)

    monkeypatch.setattr(mail, "send", down)


def test_a_code_goes_out_in_one_email_with_a_verification_id(client, mail):
    response = request_code(client)

    assert response.status_code == 200
    body = response.get_json()
    assert set(body) == {"verification_id", "resend_after_seconds"}
    assert isinstance(body["verification_id"], str) and body["verification_id"]
    assert len(mail.outbox) == 1
    assert mail.outbox[0].to == EMAIL
    assert len(last_code(mail)) == 6
    assert last_code(mail) in mail.outbox[0].text
    assert last_code(mail) in mail.outbox[0].html


def test_request_code_without_a_verification_id_starts_a_new_request_each_time(
    client,
):
    first = start(client)
    second = start(client)

    assert first != second


def test_a_resend_keeps_the_same_request_and_sends_another_email(client, mail):
    first = start(client)

    second = start(client, verification_id=first)

    assert second == first
    assert len(mail.outbox) == 2


def test_the_answer_is_the_same_for_a_new_and_a_known_email(
    client, mail
):
    vid = start(client)
    assert verify_code(client, vid, last_code(mail)).status_code == 200

    known = request_code(client, EMAIL).get_json()
    new = request_code(client, OTHER_EMAIL).get_json()

    expected = {"verification_id", "resend_after_seconds"}
    assert set(known) == set(new) == expected
    assert known["resend_after_seconds"] == new["resend_after_seconds"]


@pytest.mark.parametrize(
    "login",
    ["", "noura@", "a@@example.com", "noura@example", "a b@example.com",
     "nora@@example.com", "نورة@example.com", "no", "1noura", "no-ura",
     "نورة", "n" * 21],
)
def test_a_bad_login_is_refused_and_nothing_is_sent(client, mail, login):
    response = request_code(client, login)

    error = error_of(response, 422, "validation_error")
    assert error["details"][0]["field"] == "login"
    assert error["details"][0]["code"] == "invalid_login"
    assert mail.outbox == []


def test_a_bad_login_is_never_repeated_in_the_answer(client):
    response = request_code(client, "private@@example.com")

    assert "private" not in response.get_data(as_text=True)


def test_an_email_is_the_same_in_capitals_and_with_spaces(client, mail):
    response = request_code(client, "  Noura@Example.com  ")

    assert response.status_code == 200
    assert mail.outbox[0].to == EMAIL


def test_request_code_needs_a_login(client):
    response = client.post("/api/v1/auth/request-code", json={})

    error = error_of(response, 422, "validation_error")
    assert error["details"][0]["field"] == "login"


def test_request_code_refuses_unknown_fields(client, mail):
    response = client.post(
        "/api/v1/auth/request-code",
        json={"login": EMAIL, "country": "SA"},
    )

    error_of(response, 422, "validation_error")
    assert mail.outbox == []


def test_request_code_needs_a_json_body(client):
    response = client.post("/api/v1/auth/request-code", data="login=1")

    error_of(response, 400, "invalid_json")


DAY = 24 * 3600


def test_the_21st_code_of_a_day_is_refused_and_nothing_is_sent(client, mail):
    for _ in range(20):
        start(client)

    response = request_code(client)

    error = error_of(response, 429, "too_many_codes")
    assert error["retry_after_seconds"] == DAY
    assert response.headers["Retry-After"] == str(DAY)
    assert len(mail.outbox) == 20


def test_resends_count_toward_the_same_limit(client, mail):
    vid = start(client)
    for _ in range(19):
        start(client, verification_id=vid)

    response = request_code(client, verification_id=vid)

    error_of(response, 429, "too_many_codes")
    assert len(mail.outbox) == 20


def test_the_limit_belongs_to_the_email(client):
    for _ in range(20):
        start(client)

    assert request_code(client, OTHER_EMAIL).status_code == 200


def test_the_window_slides_and_the_answer_says_when_to_come_back(
    client, clock
):
    for _ in range(20):
        start(client)
        clock.advance(minutes=1)

    refused = request_code(client)

    wait = DAY - 20 * 60
    error = error_of(refused, 429, "too_many_codes")
    assert error["retry_after_seconds"] == wait
    assert refused.headers["Retry-After"] == str(wait)

    clock.advance(seconds=wait - 1)
    error_of(request_code(client), 429, "too_many_codes")
    clock.advance(seconds=1)
    assert request_code(client).status_code == 200


def test_a_refused_request_is_not_counted_again(client, clock):
    for _ in range(20):
        start(client)
    for _ in range(5):
        error_of(request_code(client), 429, "too_many_codes")

    clock.advance(hours=24)

    assert request_code(client).status_code == 200


def test_a_sign_in_starts_the_count_of_the_email_again(client, mail):
    for _ in range(19):
        start(client)
    vid = start(client)
    assert verify_code(client, vid, last_code(mail)).status_code == 200

    assert request_code(client).status_code == 200


@pytest.fixture
def guarded(monkeypatch, clock, circle_access, otp_store, user_store):
    monkeypatch.setenv("OTP_RESEND_WAITS", "30,60,120")
    monkeypatch.setenv("OTP_MAX_SENDS_PER_DEVICE_HOUR", "3")
    monkeypatch.setenv("OTP_MAX_SENDS_PER_IP_HOUR", "5")
    monkeypatch.setenv("CLIENT_IP_HEADER", "CF-Connecting-IP")
    app = create_app(
        "testing",
        clock=clock,
        circle_access=circle_access,
        otp_store=otp_store,
        user_store=user_store,
    )
    return app.test_client()


def outbox(client):
    return client.application.extensions["email_sender"].outbox


def ask(client, login=EMAIL, device="device-aaaa", ip="203.0.113.7", vid=None):
    body = {"login": login}
    if vid is not None:
        body["verification_id"] = vid
    return client.post(
        "/api/v1/auth/request-code",
        json=body,
        headers={"X-Device-Id": device, "CF-Connecting-IP": ip},
    )


def test_the_answer_says_when_the_next_code_may_come(guarded):
    first = ask(guarded)

    assert first.status_code == 200
    assert first.get_json()["resend_after_seconds"] == 30


def test_the_wait_grows_with_each_code_and_then_stays(guarded, clock):
    vid = ask(guarded).get_json()["verification_id"]

    error = error_of(ask(guarded, vid=vid), 429, "resend_wait")
    assert error["retry_after_seconds"] == 30

    for wait, after in ((30, 60), (60, 120), (120, 120)):
        clock.advance(seconds=wait - 1)
        error_of(ask(guarded, vid=vid, device=f"device-{wait:04d}"), 429,
                 "resend_wait")
        clock.advance(seconds=1)
        answer = ask(guarded, vid=vid, device=f"device-{wait:04d}")
        assert answer.status_code == 200, answer.get_json()
        assert answer.get_json()["resend_after_seconds"] == after


def test_a_refused_wait_sends_nothing(guarded):
    ask(guarded)
    for _ in range(5):
        error_of(ask(guarded), 429, "resend_wait")

    assert len(outbox(guarded)) == 1


def test_one_device_cannot_ask_codes_for_many_people(guarded):
    for n in range(3):
        assert ask(guarded, login=f"person{n}@example.com").status_code == 200

    refused = ask(guarded, login="person9@example.com")

    error = error_of(refused, 429, "too_many_codes")
    assert error["retry_after_seconds"] == 3600
    assert len(outbox(guarded)) == 3
    assert ask(guarded, login="person9@example.com", device="device-bbbb",
               ip="198.51.100.2").status_code == 200


def test_one_network_cannot_ask_codes_for_many_people(guarded):
    for n in range(5):
        assert ask(guarded, login=f"person{n}@example.com",
                   device=f"device-{n:04d}").status_code == 200

    refused = ask(guarded, login="person9@example.com", device="device-9999")

    error_of(refused, 429, "too_many_codes")
    assert len(outbox(guarded)) == 5


def test_a_strange_device_id_is_ignored(guarded):
    for n in range(4):
        assert ask(guarded, login=f"person{n}@example.com",
                   device="x!").status_code == 200


def emailed_code(client, login=EMAIL):
    return code_sent_to(client.application.extensions["email_sender"], login)


def sign_in_on(client, device, login=EMAIL):
    answer = ask(client, login=login, device=device)
    assert answer.status_code == 200, answer.get_json()
    vid = answer.get_json()["verification_id"]
    done = verify_code(client, vid, emailed_code(client, login))
    assert done.status_code == 200, done.get_json()


STRANGER = {"device": "device-stranger", "ip": "198.51.100.9"}


def test_a_stranger_does_not_make_the_owners_phone_wait(guarded, clock):
    sign_in_on(guarded, "device-owner")
    clock.advance(seconds=1)
    assert ask(guarded, **STRANGER).status_code == 200
    error_of(ask(guarded, **STRANGER), 429, "resend_wait")

    mine = ask(guarded, device="device-owner")

    assert mine.status_code == 200, mine.get_json()
    assert mine.get_json()["resend_after_seconds"] == 30


def test_the_owners_code_makes_a_stranger_wait(guarded, clock):
    sign_in_on(guarded, "device-owner")
    clock.advance(seconds=1)
    assert ask(guarded, device="device-owner").status_code == 200

    error_of(ask(guarded, **STRANGER), 429, "resend_wait")


def test_a_known_phone_still_waits_for_its_own_codes(guarded, clock):
    sign_in_on(guarded, "device-owner")
    clock.advance(seconds=1)
    vid = ask(guarded, device="device-owner").get_json()["verification_id"]

    error_of(ask(guarded, device="device-owner", vid=vid), 429, "resend_wait")


def test_a_new_phone_waits_like_a_stranger(guarded, clock):
    sign_in_on(guarded, "device-owner")
    clock.advance(seconds=1)
    assert ask(guarded, **STRANGER).status_code == 200

    error_of(ask(guarded, device="device-newphone"), 429, "resend_wait")


def test_a_phone_is_known_only_for_the_email_it_signed_in_with(
    guarded, clock
):
    sign_in_on(guarded, "device-owner")
    clock.advance(seconds=1)
    assert ask(guarded, login=OTHER_EMAIL, **STRANGER).status_code == 200

    error_of(ask(guarded, login=OTHER_EMAIL, device="device-owner"), 429,
             "resend_wait")


def test_a_stranger_cannot_use_up_the_owners_codes_of_the_day(client, clock):
    sign_in_on(client, "device-owner")
    clock.advance(seconds=1)
    for _ in range(20):
        assert ask(client, **STRANGER).status_code == 200
    error_of(ask(client, **STRANGER), 429, "too_many_codes")
    error_of(ask(client, device="device-newphone"), 429, "too_many_codes")

    assert ask(client, device="device-owner").status_code == 200


def test_a_busy_network_does_not_hold_back_the_owners_phone(guarded, clock):
    sign_in_on(guarded, "device-owner")
    clock.advance(seconds=1)
    for n in range(4):
        assert ask(guarded, login=f"person{n}@example.com",
                   device=f"device-{n:04d}").status_code == 200
    late = ask(guarded, login="person9@example.com", device="device-9999")
    error_of(late, 429, "too_many_codes")

    assert ask(guarded, device="device-owner").status_code == 200


def test_a_rejected_send_does_not_count_toward_the_limit(
    client, mail, monkeypatch
):
    with monkeypatch.context() as down:
        provider_is_down(mail, down, rejected=True)
        for _ in range(5):
            error_of(request_code(client), 503, "email_unavailable")

    for _ in range(20):
        assert request_code(client).status_code == 200
    error_of(request_code(client), 429, "too_many_codes")


def test_a_resend_for_an_unknown_verification_id_is_refused(client, mail):
    response = request_code(client, verification_id="does-not-exist")

    error_of(response, 404, "verification_not_found")
    assert mail.outbox == []


def test_a_verification_id_of_another_email_is_refused(client, mail):
    vid = start(client, login=EMAIL)

    response = request_code(client, login=OTHER_EMAIL, verification_id=vid)

    error_of(response, 404, "verification_not_found")
    assert len(mail.outbox) == 1  # only the first request sent something


def test_a_finished_verification_id_cannot_be_used_for_a_resend(client, mail):
    vid = start(client)
    assert verify_code(client, vid, last_code(mail)).status_code == 200

    response = request_code(client, verification_id=vid)

    error_of(response, 404, "verification_not_found")


def test_no_email_is_sent_into_a_request_that_has_no_tries_left(client, mail):
    vid = start(client)
    wrong = wrong_code_for(last_code(mail))
    for _ in range(3):
        error_of(verify_code(client, vid, wrong), 422, "invalid_code")

    response = request_code(client, verification_id=vid)

    error_of(response, 429, "too_many_attempts")
    assert len(mail.outbox) == 1


def test_a_provider_failure_gives_503(client, mail, monkeypatch):
    provider_is_down(mail, monkeypatch)

    response = request_code(client)

    error_of(response, 503, "email_unavailable")


def test_a_rejected_first_send_retains_history_without_otp_expiration(
    client, mail, monkeypatch, otp_store
):
    provider_is_down(mail, monkeypatch, rejected=True)
    request_code(client)

    request = next(iter(otp_store._requests.values()))
    send = next(iter(otp_store._sends.values()))
    assert request.expires_at is None
    assert send.status == "failed"


def test_a_failed_resend_keeps_the_request_so_the_user_can_try_again(
    client, mail, monkeypatch
):
    vid = start(client)
    first_code = last_code(mail)
    with monkeypatch.context() as down:
        provider_is_down(mail, down)
        error_of(
            request_code(client, verification_id=vid), 503, "email_unavailable"
        )

    assert verify_code(client, vid, first_code).status_code == 200


def test_the_right_code_signs_the_user_in(client, mail):
    vid = start(client)

    response = verify_code(client, vid, last_code(mail))

    assert response.status_code == 200
    body = response.get_json()
    assert set(body) == {
        "access_token",
        "access_token_expires_at",
        "refresh_token",
        "account",
    }
    assert body["account"]["email"] == EMAIL
    assert body["account"]["first_name"] is None
    assert body["account"]["profile_complete"] is False


def test_the_access_token_from_verify_code_works(client, mail):
    vid = start(client)
    body = verify_code(client, vid, last_code(mail)).get_json()

    response = client.get(
        "/api/v1/auth/session", headers=bearer(body["access_token"])
    )

    assert response.status_code == 200
    assert response.get_json()["account_id"] == body["account"]["id"]


def test_the_refresh_token_from_verify_code_works(client, mail):
    vid = start(client)
    body = verify_code(client, vid, last_code(mail)).get_json()

    response = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": body["refresh_token"]}
    )

    assert response.status_code == 200
    assert response.get_json()["access_token"]


def test_the_same_email_is_the_same_user_every_time(client, mail):
    first = verify_code(client, start(client), last_code(mail)).get_json()
    second = verify_code(client, start(client), last_code(mail)).get_json()

    assert second["account"]["id"] == first["account"]["id"]
    assert second["access_token"] != first["access_token"]
    assert second["refresh_token"] != first["refresh_token"]


def test_different_emails_are_different_users(client, mail):
    first = verify_code(
        client, start(client, EMAIL), last_code(mail, EMAIL)
    ).get_json()
    second = verify_code(
        client, start(client, OTHER_EMAIL), last_code(mail, OTHER_EMAIL)
    ).get_json()

    assert second["account"]["id"] != first["account"]["id"]


def test_the_profile_of_a_returning_user_is_returned(client, mail):
    first = verify_code(client, start(client), last_code(mail)).get_json()
    client.put(
        "/api/v1/accounts/me/profile",
        json={
            "first_name": "Leen",
            "last_name": "Algraawi",
            "display_name": "Leen",
        },
        headers=bearer(first["access_token"]),
    )

    second = verify_code(client, start(client), last_code(mail)).get_json()

    assert second["account"]["first_name"] == "Leen"
    assert second["account"]["profile_complete"] is True


def test_arabic_digits_are_accepted_for_the_code(client, mail):
    vid = start(client)

    response = verify_code(client, vid, arabic_indic(last_code(mail)))

    assert response.status_code == 200


def test_spaces_around_the_code_are_ignored(client, mail):
    vid = start(client)

    response = verify_code(client, vid, f" {last_code(mail)} ")

    assert response.status_code == 200


def test_a_wrong_code_is_refused_and_the_request_stays_open(
    client, mail, otp_store
):
    vid = start(client)
    real = last_code(mail)

    error_of(
        verify_code(client, vid, wrong_code_for(real)), 422, "invalid_code"
    )

    assert otp_store.get_request(vid).wrong_tries == 1
    assert verify_code(client, vid, real).status_code == 200


def test_the_right_code_still_works_on_the_third_try(client, mail):
    vid = start(client)
    real = last_code(mail)
    wrong = wrong_code_for(real)
    error_of(verify_code(client, vid, wrong), 422, "invalid_code")
    error_of(verify_code(client, vid, wrong), 422, "invalid_code")

    assert verify_code(client, vid, real).status_code == 200


def test_after_three_wrong_tries_even_the_right_code_is_refused(
    client, mail
):
    vid = start(client)
    real = last_code(mail)
    wrong = wrong_code_for(real)
    for _ in range(3):
        error_of(verify_code(client, vid, wrong), 422, "invalid_code")

    response = verify_code(client, vid, real)

    error_of(response, 429, "too_many_attempts")


def test_a_resend_does_not_give_new_tries(client, mail):
    vid = start(client)
    wrong = wrong_code_for(last_code(mail))
    error_of(verify_code(client, vid, wrong), 422, "invalid_code")
    error_of(verify_code(client, vid, wrong), 422, "invalid_code")

    start(client, verification_id=vid)
    new_code = last_code(mail)
    error_of(
        verify_code(client, vid, wrong_code_for(new_code)),
        422,
        "invalid_code",
    )

    error_of(verify_code(client, vid, new_code), 429, "too_many_attempts")


def test_a_new_request_has_its_own_three_tries(client, mail):
    vid = start(client)
    wrong = wrong_code_for(last_code(mail))
    for _ in range(3):
        error_of(verify_code(client, vid, wrong), 422, "invalid_code")

    new_vid = start(client)

    assert new_vid != vid
    assert verify_code(client, new_vid, last_code(mail)).status_code == 200


def test_a_code_made_for_another_email_is_wrong(client, mail):
    vid = start(client, EMAIL)
    start(client, OTHER_EMAIL)

    response = verify_code(client, vid, last_code(mail, OTHER_EMAIL))

    error_of(response, 422, "invalid_code")


def test_a_code_works_until_300_seconds_after_it_was_sent(client, mail, clock):
    vid = start(client)
    clock.advance(seconds=300)

    assert verify_code(client, vid, last_code(mail)).status_code == 200


def test_a_wrong_code_is_expired_only_after_300_seconds(
    client, mail, clock, otp_store
):
    vid = start(client)
    wrong = wrong_code_for(last_code(mail))
    clock.advance(seconds=300)

    error_of(verify_code(client, vid, wrong), 422, "invalid_code")
    assert otp_store.get_request(vid).wrong_tries == 1

    clock.advance(seconds=1)

    error_of(verify_code(client, vid, wrong), 422, "code_expired")
    assert otp_store.get_request(vid).wrong_tries == 1


def test_an_expired_code_is_reported_as_expired_and_costs_no_try(
    client, mail, clock, otp_store
):
    vid = start(client)
    old_code = last_code(mail)
    clock.advance(seconds=301)

    error_of(verify_code(client, vid, old_code), 422, "code_expired")

    assert otp_store.get_request(vid).wrong_tries == 0


def test_expired_attempts_never_lock_the_request(client, mail, clock):
    vid = start(client)
    old_code = last_code(mail)
    clock.advance(minutes=10)
    for _ in range(5):
        error_of(verify_code(client, vid, old_code), 422, "code_expired")

    start(client, verification_id=vid)

    assert verify_code(client, vid, last_code(mail)).status_code == 200


def test_a_resend_restarts_the_five_minutes(client, mail, clock):
    vid = start(client)
    clock.advance(minutes=4)
    start(client, verification_id=vid)
    clock.advance(minutes=4)

    assert verify_code(client, vid, last_code(mail)).status_code == 200


def test_a_finished_request_cannot_sign_in_again(client, mail):
    vid = start(client)
    code = last_code(mail)
    assert verify_code(client, vid, code).status_code == 200

    response = verify_code(client, vid, code)

    error_of(response, 422, "code_already_used")


def test_after_signing_in_a_new_request_works(client, mail):
    first = verify_code(client, start(client), last_code(mail)).get_json()

    vid = start(client)
    second = verify_code(client, vid, last_code(mail))

    assert second.status_code == 200
    assert second.get_json()["account"]["id"] == first["account"]["id"]


def test_a_code_for_an_unknown_verification_id_is_refused(client):
    response = verify_code(client, "does-not-exist", "123456")

    error_of(response, 404, "verification_not_found")


@pytest.mark.parametrize(
    "code", ["", "12345", "1234567", "abcdef", "12 456", "1234.6"]
)
def test_a_badly_formed_code_is_refused_without_costing_a_try(
    client, mail, otp_store, code
):
    vid = start(client)

    response = verify_code(client, vid, code)

    error = error_of(response, 422, "validation_error")
    assert error["details"][0]["field"] == "code"
    assert error["details"][0]["code"] == "invalid_code_format"
    assert otp_store.get_request(vid).wrong_tries == 0


def test_a_badly_formed_code_is_never_repeated_in_the_answer(client, mail):
    vid = start(client)

    response = verify_code(client, vid, "abc123x")

    assert "abc123x" not in response.get_data(as_text=True)


def test_verify_code_needs_both_fields_and_refuses_unknown_ones(client, mail):
    vid = start(client)

    missing = client.post(
        "/api/v1/auth/verify-code", json={"verification_id": vid}
    )
    extra = client.post(
        "/api/v1/auth/verify-code",
        json={"verification_id": vid, "code": "123456", "login": EMAIL},
    )

    error_of(missing, 422, "validation_error")
    error_of(extra, 422, "validation_error")


def test_the_codes_sent_and_the_sign_ins_are_counted(client, mail):
    verification_id = start(client)

    signed_in = verify_code(client, verification_id, last_code(mail))

    assert signed_in.status_code == 200
    assert metrics.count("sign_in.code_sent") == 1
    assert metrics.count("sign_in.completed") == 1


def test_a_wrong_code_is_counted(client, mail):
    verification_id = start(client)

    verify_code(client, verification_id, wrong_code_for(last_code(mail)))

    assert metrics.count("sign_in.invalid_code") == 1


def with_username(user_store, username="noura_1"):
    user, _ = user_store.get_or_create_by_email(EMAIL, datetime.now(UTC))
    user_store.update_profile(user.id, username=username)
    return user


@pytest.mark.parametrize("written", ["noura_1", "@Noura_1 "])
def test_a_username_gets_its_code_at_the_email_of_its_account(
    client, mail, user_store, written
):
    user = with_username(user_store)

    vid = start(client, written)

    signed_in = verify_code(client, vid, last_code(mail)).get_json()
    assert signed_in["account"]["id"] == user.id


def test_a_username_nobody_has_is_said_and_sends_nothing(client, mail):
    error_of(request_code(client, "nobody"), 404, "username_not_found")
    assert mail.outbox == []


def test_only_the_last_code_of_a_request_works(client, mail):
    vid = start(client)
    first = last_code(mail)
    start(client, verification_id=vid)
    second = last_code(mail)

    if first != second:
        error_of(verify_code(client, vid, first), 422, "invalid_code")
    assert verify_code(client, vid, second).status_code == 200


def test_the_server_keeps_no_readable_code(client, mail, otp_store):
    vid = start(client)

    request = otp_store.get_request(vid)

    assert last_code(mail) not in repr(request)
    assert len(request.code_hash) == 64
