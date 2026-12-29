from flask import Response, jsonify


def private(response: Response) -> Response:
    """Care data changes often and is private so no cache keeps it"""
    response.headers["Cache-Control"] = "no-store"
    return response


def answer(body: dict, status: int = 200) -> Response:
    """One JSON answer that no cache keeps"""
    response = private(jsonify(body))
    response.status_code = status
    return response
