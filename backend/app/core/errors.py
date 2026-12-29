from flask import g, jsonify


class ApiError(Exception):
    """An error the API chose to return"""

    status = 400
    default_code = "bad_request"
    default_message = "The request could not be processed."

    def __init__(
        self, message=None, *, code=None, details=None, retry_after=None
    ):
        self.message = message or self.default_message
        self.code = code or self.default_code
        self.details = details
        self.retry_after = retry_after
        super().__init__(self.message)


class BadRequest(ApiError):
    """400: the request cannot be read (not JSON for example)"""
    status = 400
    default_code = "bad_request"
    default_message = "The request is malformed."


class Unauthorized(ApiError):
    """401: no valid sign-in"""
    status = 401
    default_code = "unauthorized"
    default_message = "Authentication is required."


class Forbidden(ApiError):
    """403: signed in but not allowed to do this"""
    status = 403
    default_code = "forbidden"
    default_message = "You do not have access to this resource."


class NotFound(ApiError):
    """404: no such thing or one the asker may not know exists"""
    status = 404
    default_code = "not_found"
    default_message = "The resource was not found."


class ValidationFailed(ApiError):
    """422: the request was read but its values are not accepted"""
    status = 422
    default_code = "validation_error"
    default_message = "The request is not valid."


class Conflict(ApiError):
    """409: the data changed since the app read it"""
    status = 409
    default_code = "conflict"
    default_message = "The resource changed before this request completed."


class TooManyRequests(ApiError):
    """429: too many tries; `retry_after` says when to come back"""
    status = 429
    default_code = "too_many_requests"
    default_message = "Too many requests. Try again later."


class ServiceUnavailable(ApiError):
    """503: a service we depend on cannot answer now"""
    status = 503
    default_code = "service_unavailable"
    default_message = (
        "The service is not available right now. Try again later."
    )


def error_response(
    status: int, code: str, message: str, details=None, retry_after=None
):
    body = {
        "error": {
            "code": code,
            "message": message,
            "request_id": g.get("request_id"),
        }
    }
    if details:
        body["error"]["details"] = details
    if retry_after is not None:
        body["error"]["retry_after_seconds"] = retry_after
    response = jsonify(body)
    response.status_code = status
    if retry_after is not None:
        response.headers["Retry-After"] = str(retry_after)
    if status == 401:
        response.headers["WWW-Authenticate"] = "Bearer"
    return response
