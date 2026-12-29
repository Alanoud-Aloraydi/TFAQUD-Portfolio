"""The health check knows the newest migration without a database."""

from pathlib import Path

from app.core.health import expected_revision

VERSIONS = Path(__file__).resolve().parents[1] / "migrations" / "versions"


def test_the_expected_revision_is_the_newest_migration():
    newest = max(path.name[:4] for path in VERSIONS.glob("0*.py"))

    assert expected_revision() == newest
