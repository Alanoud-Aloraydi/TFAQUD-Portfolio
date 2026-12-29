import base64
import hashlib
import logging
from uuid import UUID

import httpx

from app.core.resilience import CircuitBreaker
from app.files.signature import signed_url

log = logging.getLogger(__name__)

LINK_SECONDS = 5 * 60


class Bucket:
    """A private S3-compatible bucket such as Backblaze B2"""

    def __init__(
        self, *, endpoint: str, name: str, region: str, key_id: str,
        secret: str, clock, client: httpx.Client | None = None,
    ):
        self._url = f"{endpoint.rstrip('/')}/{name}"
        self._region = region
        self._key_id = key_id
        self._secret = secret
        self._clock = clock
        self._client = client or httpx.Client(timeout=20)
        self._breaker = CircuitBreaker("bucket")

    def link(self, file_id: UUID, method: str = "GET") -> str:
        """A link that opens this file only and only for a few minutes"""
        return signed_url(
            method,
            f"{self._url}/{file_id}",
            region=self._region,
            key_id=self._key_id,
            secret=self._secret,
            now=self._clock.now(),
            seconds=LINK_SECONDS,
        )

    def put(self, file_id: UUID, data: bytes, content_type: str) -> bool:
        """Whether the bucket has the whole file"""
        # The bucket refuses the file when a byte changed on the way
        checksum = base64.b64encode(hashlib.md5(data).digest()).decode()
        return self._ask(
            "PUT", file_id, content=data,
            headers={"Content-Type": content_type, "Content-MD5": checksum},
        )

    def delete(self, file_id: UUID) -> bool:
        """Whether the file is gone, also when it was not there"""
        # B2 hides it and the bucket's lifecycle rule removes it a day later
        return self._ask("DELETE", file_id)

    def _ask(self, method: str, file_id: UUID, **request) -> bool:
        if not self._breaker.allow():
            return False
        try:
            response = self._client.request(
                method, self.link(file_id, method), **request
            )
        except httpx.HTTPError as error:
            # The error text can hold the signed link
            log.warning("The bucket did not answer: %s", type(error).__name__)
            self._breaker.record_failure()
            return False
        if response.is_success:
            self._breaker.record_success()
            return True
        log.warning("The bucket refused: %s", response.status_code)
        self._breaker.record_failure()
        return False
