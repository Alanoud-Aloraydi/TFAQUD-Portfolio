import threading
from datetime import datetime, timezone

import pytest

from app.core.errors import Conflict
from app.users.store import InMemoryUserStore

STORES = [InMemoryUserStore]

EMAIL = "noura@example.com"
OTHER_EMAIL = "sara@example.com"
NAMES = {"first_name": "Leen", "last_name": "Algraawi", "display_name": "Leen"}
NOW = datetime(2026, 10, 15, 12, 0, 0, tzinfo=timezone.utc)


@pytest.fixture(params=STORES)
def store(request):
    return request.param()


def test_a_new_email_creates_a_user_without_a_profile(store):
    user, created = store.get_or_create_by_email(EMAIL, NOW)

    assert created is True
    assert user.email == EMAIL
    assert user.created_at == NOW
    names = (user.first_name, user.last_name, user.display_name)
    assert names == (None, None, None)
    assert user.profile_complete is False


def test_the_same_email_gives_the_same_user(store):
    first, created_first = store.get_or_create_by_email(EMAIL, NOW)
    second, created_second = store.get_or_create_by_email(EMAIL, NOW)

    assert second.id == first.id
    assert (created_first, created_second) == (True, False)


def test_different_emails_give_different_users(store):
    first, _ = store.get_or_create_by_email(EMAIL, NOW)
    second, _ = store.get_or_create_by_email(OTHER_EMAIL, NOW)

    assert first.id != second.id


def test_get_finds_a_user_by_id(store):
    user, _ = store.get_or_create_by_email(EMAIL, NOW)

    assert store.get(user.id) == user
    assert store.get("does-not-exist") is None


def test_update_profile_replaces_the_three_names(store):
    user, _ = store.get_or_create_by_email(EMAIL, NOW)

    updated = store.update_profile(user.id, **NAMES)

    assert (updated.first_name, updated.last_name, updated.display_name) == (
        "Leen",
        "Algraawi",
        "Leen",
    )
    assert updated.profile_complete is True
    assert store.get(user.id) == updated


def test_update_profile_of_an_unknown_user_is_none(store):
    assert store.update_profile("does-not-exist", **NAMES) is None


def test_the_public_form_of_a_user_has_no_secret_fields(store):
    user, _ = store.get_or_create_by_email(EMAIL, NOW)

    assert set(user.to_dict()) == {
        "id",
        "email",
        "username",
        "phone_number",
        "first_name",
        "last_name",
        "display_name",
        "profile_complete",
        "policy_version",
        "policy_accepted",
        "app_mode",
        "birth_date",
        "city",
    }


def test_twenty_sign_ins_at_once_create_one_user(store):
    results = []
    lock = threading.Lock()
    barrier = threading.Barrier(20)

    def target():
        barrier.wait()
        outcome = store.get_or_create_by_email(EMAIL, NOW)
        with lock:
            results.append(outcome)

    threads = [threading.Thread(target=target) for _ in range(20)]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()

    assert len({user.id for user, _ in results}) == 1
    assert [created for _, created in results].count(True) == 1


def test_a_username_belongs_to_one_account(store):
    first, _ = store.get_or_create_by_email(EMAIL, NOW)
    second, _ = store.get_or_create_by_email(OTHER_EMAIL, NOW)
    store.update_profile(first.id, username="noura")

    with pytest.raises(Conflict) as refused:
        store.update_profile(second.id, username="noura")

    assert refused.value.code == "username_taken"
    assert store.update_profile(first.id, username="noura").id == first.id
    assert store.find_by_username("noura").id == first.id


def test_an_identity_finds_its_account_and_apples_token(store):
    user, _ = store.get_or_create_by_email(EMAIL, NOW)
    store.link_identity(user.id, "google", "g-1", None)
    store.link_identity(user.id, "apple", "a-1", "token")

    assert store.find_by_identity("google", "g-1").id == user.id
    assert store.find_by_identity("apple", "g-1") is None
    assert store.identity_tokens(user.id) == ["token"]


def test_agreeing_to_the_policy_is_remembered(store):
    user, _ = store.get_or_create_by_email(EMAIL, NOW)
    assert user.to_dict()["policy_accepted"] is False

    assert store.accept_policy(user.id, NOW).to_dict()["policy_accepted"]
