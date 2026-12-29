import re
from pathlib import Path

import pytest

from app.core.cities import CITIES, find_city
from app.core.clock import is_zone

APP_LISTS = (
    Path(__file__).parents[2] / "app" / "lib" / "core" / "constants" / "cities"
)

GROUP = re.compile(
    r"CityGroup\('([^']+)', '([^']+)', <String>\[(.*?)\]\)", re.DOTALL
)


def _app_groups() -> list[tuple[str, str, list[str]]]:
    return [
        (country, zone, re.findall(r"'([^']+)'", names))
        for name in ("asian_cities.dart", "african_cities.dart")
        for country, zone, names in GROUP.findall(
            (APP_LISTS / name).read_text(encoding="utf-8")
        )
    ]


@pytest.mark.parametrize("typed", ["القاهرة", " القاهره ", "القَاهِرة"])
def test_a_city_is_found_however_its_letters_are_typed(typed):
    city = find_city(typed)

    assert (city.name, city.country) == ("القاهرة", "EG")
    assert city.latitude == pytest.approx(30.06, abs=0.1)
    assert city.longitude == pytest.approx(31.25, abs=0.1)


def test_two_cities_of_one_name_stay_apart():
    assert find_city("طرابلس (ليبيا)").country == "LY"
    assert find_city("طرابلس (لبنان)").country == "LB"
    assert find_city("طرابلس") is None


def test_a_city_typed_by_hand_is_not_found():
    assert find_city("لندن") is None
    assert find_city("") is None
    assert find_city(None) is None


def test_the_app_offers_exactly_the_cities_the_server_knows():
    offered = [name for _, _, names in _app_groups() for name in names]

    assert len(offered) == len(set(offered)) == len(CITIES)
    assert set(offered) == {city.name for city in CITIES.values()}


def test_every_country_of_the_app_has_a_zone_the_server_knows():
    zones = {zone for _, zone, _ in _app_groups()}

    assert len(zones) == 24
    assert all(is_zone(zone) for zone in zones)
