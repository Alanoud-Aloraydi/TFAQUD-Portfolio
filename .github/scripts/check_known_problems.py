"""Ask osv.dev which locked packages of the server and the app have a known
security problem, and fail when one does.

    python .github/scripts/check_known_problems.py
"""

import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
URL = "https://api.osv.dev/v1/querybatch"


def server_packages():
    text = (ROOT / "backend/constraints.txt").read_text(encoding="utf-8")
    return re.findall(r"^([\w.-]+)==(\S+)$", text, flags=re.M)


def app_packages():
    text = (ROOT / "app/pubspec.lock").read_text(encoding="utf-8")
    entries = re.findall(r"^  (\w+):\n((?:    .*\n)+)", text, flags=re.M)
    return [
        (name, re.search(r'version: "([^"]+)"', entry).group(1))
        for name, entry in entries
        if "source: hosted" in entry
    ]


def main():
    packages = [("PyPI", *package) for package in server_packages()]
    packages += [("Pub", *package) for package in app_packages()]
    queries = [
        {"package": {"ecosystem": ecosystem, "name": name}, "version": version}
        for ecosystem, name, version in packages
    ]
    request = urllib.request.Request(
        URL,
        data=json.dumps({"queries": queries}).encode(),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        results = json.load(response)["results"]
    found = 0
    for (_, name, version), result in zip(packages, results, strict=True):
        for problem in result.get("vulns", []):
            found += 1
            page = f"https://osv.dev/vulnerability/{problem['id']}"
            print(f"::error::{name} {version}: {page}")
    print(f"{len(packages)} packages, {found} known problem(s).")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
