import os
import threading
import time
from collections import Counter

_lock = threading.Lock()
_counts: Counter[str] = Counter()
_started_at = time.time()


def increment(name: str, by: int = 1) -> None:
    """Add `by` to the counter `name`"""
    with _lock:
        _counts[name] += by


def count(name: str) -> int:
    """The counter `name` now (tests read it)"""
    with _lock:
        return _counts[name]


def snapshot() -> dict:
    """Every counter of this process and since when it counts"""
    with _lock:
        counts = dict(sorted(_counts.items()))
    return {
        "process": os.getpid(),
        "counting_since": int(_started_at),
        "counts": counts,
    }


def reset() -> None:
    """Start from zero (tests)"""
    with _lock:
        _counts.clear()
