"""The dependency rules of the packages in app."""

import ast
from pathlib import Path

import pytest

APP = Path(__file__).resolve().parents[1] / "app"

# The files that speak HTTP or start the app
OUTER = {
    "routes", "support", "command", "keep_only", "factory", "decorators",
    "health",
}

FLASK_IN_CORE = {
    "background", "database", "error_handlers", "errors", "extensions",
    "internal_access", "protection", "responses", "validation",
}


def module_of(path: Path) -> tuple[str, ...]:
    parts = path.relative_to(APP).with_suffix("").parts
    return parts[:-1] if parts[-1] == "__init__" else parts


def is_outer(module: tuple[str, ...]) -> bool:
    return module[-1] in OUTER or module[-1].endswith("_routes")


def imports_of(source: str) -> set[str]:
    """Every module the source imports, also inside its functions."""
    found = set()
    for node in ast.walk(ast.parse(source)):
        if isinstance(node, ast.Import):
            found |= {name.name for name in node.names}
        elif isinstance(node, ast.ImportFrom) and node.module:
            found.add(node.module)
    return found


def packages_in(imports: set[str]) -> set[str]:
    return {
        name.split(".")[1] for name in imports if name.startswith("app.")
    }


def reached_from(package: str, uses: dict[str, set[str]]) -> set[str]:
    reached, waiting = set(), list(uses.get(package, ()))
    while waiting:
        following = waiting.pop()
        if following not in reached:
            reached.add(following)
            waiting.extend(uses.get(following, ()))
    return reached


@pytest.fixture(scope="module")
def modules():
    return {
        module_of(path): imports_of(path.read_text(encoding="utf-8"))
        for path in APP.rglob("*.py")
    }


@pytest.fixture(scope="module")
def uses(modules):
    """The packages that the logic of each package imports."""
    found = {}
    for module, imports in modules.items():
        if len(module) > 1 and not is_outer(module):
            others = packages_in(imports) - {module[0]}
            found.setdefault(module[0], set()).update(others)
    return found


def test_the_modules_were_found(modules, uses):
    assert ("care", "circles") in modules
    assert "core" in uses["care"]


def test_core_knows_no_feature(uses):
    assert uses["core"] == set()


def test_no_package_depends_on_itself_through_others(uses):
    circular = {
        package for package in uses if package in reached_from(package, uses)
    }

    assert circular == set()


def test_only_the_outer_files_know_flask(modules):
    def may_know(module):
        return (
            is_outer(module)
            or (module[0] == "core" and module[-1] in FLASK_IN_CORE)
            or module == ("care", "authz")
        )

    knows_flask = {
        ".".join(module)
        for module, imports in modules.items()
        if len(module) > 1
        and not may_know(module)
        and any(name.split(".")[0].startswith("flask") for name in imports)
    }

    assert knows_flask == set()


def test_routes_leave_the_queries_to_the_services(modules):
    queries = {
        ".".join(module)
        for module, imports in modules.items()
        if len(module) > 1
        and (module[-1] == "routes" or module[-1].endswith("_routes"))
        and any(name.startswith("sqlalchemy") for name in imports)
    }

    assert queries == set()


def test_a_circle_of_packages_is_seen():
    uses = {"a": {"b"}, "b": {"c"}, "c": {"a"}, "d": {"a"}}

    assert "a" in reached_from("a", uses)
    assert "d" not in reached_from("d", uses)
