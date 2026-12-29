"""The answers and fields every route shares."""

import pytest
from pydantic import ValidationError

from app.core.errors import ValidationFailed
from app.core.fields import Name50
from app.core.responses import answer
from app.core.validation import DateRange, Dto, parse_query


class Person(Dto):
    """A request body with a name."""

    name: Name50


def test_no_answer_is_kept_by_a_cache(app):
    with app.test_request_context():
        saved = answer({"id": 1}, 201)

    assert saved.status_code == 201
    assert saved.get_json() == {"id": 1}
    assert saved.headers["Cache-Control"] == "no-store"


def test_a_range_is_read_from_the_address(app):
    with app.test_request_context("/?from=2026-10-01&to=2026-10-31"):
        days = parse_query(DateRange)

    assert (days.to_date - days.from_date).days == 30


@pytest.mark.parametrize(
    "query",
    ["", "from=2026-10-01", "from=2026-10-02&to=2026-10-01", "from=x&to=y"],
)
def test_a_wrong_range_has_the_code_of_its_route(app, query):
    with app.test_request_context(f"/?{query}"):
        with pytest.raises(ValidationFailed) as refused:
            parse_query(DateRange, "invalid_measurement_range")

    assert refused.value.code == "invalid_measurement_range"


@pytest.mark.parametrize("name", ["", "   ", "نورة\nعلي", "ن" * 51])
def test_a_name_is_one_short_line(name):
    with pytest.raises(ValidationError):
        Person(name=name)


def test_a_name_loses_the_spaces_around_it():
    assert Person(name=" نورة ").name == "نورة"
