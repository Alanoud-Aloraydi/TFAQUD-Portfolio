"""The Arab cities the app offers with their country and centre"""
import csv
import unicodedata
from dataclasses import dataclass
from pathlib import Path

# The points come from GeoNames (CC BY 4.0)
_FILE = Path(__file__).with_name("arab_cities.csv")

_SAME_LETTERS = str.maketrans("أإآةى", "اااهي")


@dataclass(frozen=True)
class City:
    """A listed city and the point its times and weather are read for"""

    name: str
    country: str
    latitude: float
    longitude: float


def _key(name: str) -> str:
    """The name without the differences people type"""
    plain = "".join(
        letter for letter in name if not unicodedata.combining(letter)
    )
    return " ".join(plain.translate(_SAME_LETTERS).split())


def _read() -> dict[str, City]:
    with _FILE.open(encoding="utf-8", newline="") as file:
        return {
            _key(row["city"]): City(
                row["city"],
                row["country"],
                float(row["latitude"]),
                float(row["longitude"]),
            )
            for row in csv.DictReader(file)
        }


CITIES = _read()


def find_city(name: str | None) -> City | None:
    """Return the listed city or None for one typed by hand"""
    return CITIES.get(_key(name or ""))
