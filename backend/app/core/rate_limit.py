import math
import threading
import time


class RateLimiter:
    """A token bucket per caller; each worker process counts on its own"""

    def __init__(self, per_minute: int, burst: int, timer=time.monotonic):
        self._rate = per_minute / 60
        self._burst = burst
        self._timer = timer
        self._lock = threading.Lock()
        self._buckets: dict[str, tuple[float, float]] = {}
        self._full_after = burst / self._rate
        self._cleaned_at = timer()

    def wait_for(self, caller: str) -> int:
        """Take one request or say how many seconds until the next"""
        now = self._timer()
        with self._lock:
            self._forget_idle(now)
            left, seen_at = self._buckets.get(caller, (self._burst, now))
            left = min(self._burst, left + (now - seen_at) * self._rate)
            if left < 1:
                self._buckets[caller] = (left, now)
                return max(1, math.ceil((1 - left) / self._rate))
            self._buckets[caller] = (left - 1, now)
            return 0

    def _forget_idle(self, now: float) -> None:
        if now - self._cleaned_at < self._full_after:
            return
        self._cleaned_at = now
        self._buckets = {
            caller: bucket for caller, bucket in self._buckets.items()
            if now - bucket[1] < self._full_after
        }
