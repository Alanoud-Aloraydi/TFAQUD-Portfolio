import json
from datetime import date
from io import BytesIO
from urllib.parse import parse_qs, urlparse

import pytest

from app.core.errors import NotFound, ServiceUnavailable
from app.prayer_times import service as prayer_times

RIYADH = "Asia/Riyadh"


def _payload(day: str, method: int = 4,
             timezone: str = "Asia/Riyadh") -> bytes:
    return json.dumps({
        "code": 200,
        "data": {
            "date": {"gregorian": {"date": day}},
            "meta": {"method": {"id": method},
                     "timezone": timezone},
            "timings": {
                "Fajr": "04:41",
                "Dhuhr": "11:37",
                "Asr": "14:49",
                "Maghrib": "17:13",
                "Isha": "18:43",
            },
        },
    }).encode()


def test_selected_city_and_date_are_sent_once(monkeypatch):
    prayer_times._fetch_day.cache_clear()
    urls = []

    def fake_open(url, timeout):
        urls.append(url)
        assert timeout == 8
        day = url.rsplit("/", 1)[-1].split("?", 1)[0]
        return BytesIO(_payload(day))

    monkeypatch.setattr(prayer_times, "urlopen", fake_open)
    first = prayer_times.prayer_times_for("بريدة", RIYADH, date(2026, 11, 2))
    assert first["Fajr"] == "04:41"
    assert prayer_times.prayer_times_for(
        "بريدة", RIYADH, date(2026, 11, 2)
    ) == first
    prayer_times.prayer_times_for("الرياض", RIYADH, date(2026, 11, 2))
    prayer_times.prayer_times_for("بريدة", RIYADH, date(2026, 11, 3))
    assert len(urls) == 3
    assert "/timings/02-11-2026?" in urls[0]
    query = parse_qs(urlparse(urls[0]).query)
    assert query == {"latitude": ["26.326"], "longitude": ["43.975"],
                     "method": ["4"], "timezonestring": [RIYADH]}
    prayer_times._fetch_day.cache_clear()


def test_invalid_provider_method_is_not_cached(monkeypatch):
    prayer_times._fetch_day.cache_clear()
    calls = []

    def fake_open(url, timeout):
        calls.append(url)
        return BytesIO(_payload("02-11-2026", method=3))

    monkeypatch.setattr(prayer_times, "urlopen", fake_open)
    for _ in range(2):
        with pytest.raises(ServiceUnavailable) as error:
            prayer_times.prayer_times_for("الرياض", RIYADH, date(2026, 11, 2))
        assert error.value.code == "prayer_times_unavailable"
    assert len(calls) == 2
    prayer_times._fetch_day.cache_clear()


@pytest.mark.parametrize("city,zone,method", [
    ("مسقط", "Asia/Muscat", 16),
    ("القاهرة", "Africa/Cairo", 5),
    ("بغداد", "Asia/Baghdad", 5),
    ("عمّان", "Asia/Amman", 23),
    ("الدار البيضاء", "Africa/Casablanca", 21),
])
def test_a_city_is_read_in_its_zone_by_its_country_method(
    monkeypatch, city, zone, method
):
    prayer_times._fetch_day.cache_clear()
    queries = []

    def fake_open(url, timeout):
        queries.append(parse_qs(urlparse(url).query))
        return BytesIO(_payload("02-11-2026", method=method, timezone=zone))

    monkeypatch.setattr(prayer_times, "urlopen", fake_open)
    times = prayer_times.prayer_times_for(city, zone, date(2026, 11, 2))

    assert times["Isha"] == "18:43"
    assert queries[0]["method"] == [str(method)]
    assert queries[0]["timezonestring"] == [zone]
    prayer_times._fetch_day.cache_clear()


@pytest.mark.parametrize("city", ["لندن", None])
def test_a_city_not_listed_has_no_times_and_asks_no_one(monkeypatch, city):
    def never(url, timeout):
        raise AssertionError("the provider was asked")

    monkeypatch.setattr(prayer_times, "urlopen", never)
    with pytest.raises(NotFound) as error:
        prayer_times.prayer_times_for(
            city, "Europe/London", date(2026, 11, 2)
        )
    assert error.value.code == "prayer_city_unknown"


def test_wrong_timezone_is_not_cached(monkeypatch):
    prayer_times._fetch_day.cache_clear()

    def fake_open(url, timeout):
        return BytesIO(_payload("02-11-2026", timezone="Europe/London"))

    monkeypatch.setattr(prayer_times, "urlopen", fake_open)
    with pytest.raises(ServiceUnavailable):
        prayer_times.prayer_times_for("الرياض", RIYADH, date(2026, 11, 2))
    prayer_times._fetch_day.cache_clear()


def test_a_sick_provider_is_not_called_for_a_while(monkeypatch):
    prayer_times._fetch_day.cache_clear()
    calls = []

    def down(url, timeout):
        calls.append(url)
        raise OSError("no answer")

    monkeypatch.setattr(prayer_times, "urlopen", down)
    for _ in range(3):
        with pytest.raises(ServiceUnavailable):
            prayer_times.prayer_times_for("الرياض", RIYADH, date(2026, 10, 26))

    with pytest.raises(ServiceUnavailable) as problem:
        prayer_times.prayer_times_for("جدة", RIYADH, date(2026, 10, 26))

    assert len(calls) == 3
    assert problem.value.code == "prayer_times_unavailable"
    prayer_times._fetch_day.cache_clear()


def test_a_day_already_kept_is_answered_while_the_provider_is_sick(
    monkeypatch,
):
    prayer_times._fetch_day.cache_clear()

    def answer(url, timeout):
        return BytesIO(_payload("26-10-2026"))

    monkeypatch.setattr(prayer_times, "urlopen", answer)
    kept = prayer_times.prayer_times_for("الرياض", RIYADH, date(2026, 10, 26))

    def down(url, timeout):
        raise OSError("no answer")

    monkeypatch.setattr(prayer_times, "urlopen", down)
    for day in (27, 28, 29):
        with pytest.raises(ServiceUnavailable):
            prayer_times.prayer_times_for(
                "الرياض", RIYADH, date(2026, 10, day)
            )

    assert prayer_times.prayer_times_for(
        "الرياض", RIYADH, date(2026, 10, 26)
    ) == kept
    prayer_times._fetch_day.cache_clear()
