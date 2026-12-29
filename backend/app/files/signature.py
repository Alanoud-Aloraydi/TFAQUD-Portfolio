import hashlib
import hmac
from datetime import datetime
from urllib.parse import quote, urlsplit

ALGORITHM = "AWS4-HMAC-SHA256"


def signed_url(
    method: str, url: str, *, region: str, key_id: str, secret: str,
    now: datetime, seconds: int,
) -> str:
    """The url with an AWS Signature V4 good for this method and time only"""
    parts = urlsplit(url)
    moment = now.strftime("%Y%m%dT%H%M%SZ")
    scope = f"{moment[:8]}/{region}/s3/aws4_request"
    query = "&".join(
        f"{name}={quote(value, safe='')}"
        for name, value in (
            ("X-Amz-Algorithm", ALGORITHM),
            ("X-Amz-Credential", f"{key_id}/{scope}"),
            ("X-Amz-Date", moment),
            ("X-Amz-Expires", str(seconds)),
            ("X-Amz-SignedHeaders", "host"),
        )
    )
    request = "\n".join((
        method, parts.path, query, f"host:{parts.netloc}", "", "host",
        "UNSIGNED-PAYLOAD",
    ))
    digest = hashlib.sha256(request.encode()).hexdigest()
    key = f"AWS4{secret}".encode()
    for part in scope.split("/"):
        key = _hmac(key, part)
    signature = _hmac(key, f"{ALGORITHM}\n{moment}\n{scope}\n{digest}").hex()
    return (
        f"{parts.scheme}://{parts.netloc}{parts.path}?{query}"
        f"&X-Amz-Signature={signature}"
    )


def _hmac(key: bytes, text: str) -> bytes:
    return hmac.new(key, text.encode(), hashlib.sha256).digest()
