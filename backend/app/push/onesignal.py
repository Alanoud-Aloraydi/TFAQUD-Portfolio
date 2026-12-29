import logging
import threading
from collections.abc import Collection
from uuid import NAMESPACE_URL, uuid5

from app.push.sender import FAILED, NO_DEVICE, PushMessage, SENT
from app.core.resilience import CircuitBreaker

log = logging.getLogger(__name__)


ONESIGNAL_URL = "https://api.onesignal.com/notifications?c=push"

ONESIGNAL_USER_URL = (
    "https://api.onesignal.com/apps/{app_id}/users/by/external_id/{account}"
)


def repeat_key(*parts: str) -> str:
    return str(uuid5(NAMESPACE_URL, "|".join(parts)))


def external_id(account_id: str) -> str:
    return account_id.replace("-", "")


APP_DELETED = -10

NOTIFICATION_SOUND = "tafaqod_chime.wav"

LEVEL = "ios_interruption_level"

# Hours later it would ask for a dose already taken or missed
REMINDER_SECONDS = 60 * 60

EXPIRING = {
    "dose_reminder",
    "measurement_reminder",
    "dose_snoozed",
    "measurement_snoozed",
}

# The app's own channel on Android as in `reminderChannel`
ANDROID_CHANNEL = "tafaqod.reminders"

# OneSignal sends one push per key however often it is asked
REPEAT = "idempotency_key"

TIME_SENSITIVE = {
    "dose_reminder",
    "measurement_reminder",
    "appointment_reminder",
    "dose_missed",
    "measurement_missed",
    "appointment_missed",
    "dose_snoozed",
    "measurement_snoozed",
}


class OneSignalPushSender:

    enabled = True

    def __init__(
        self,
        *,
        app_id: str,
        api_key: str,
        client=None,
        breaker: CircuitBreaker | None = None,
    ):
        self._app_id = app_id
        self._api_key = api_key
        self._client = client
        self._breaker = breaker or CircuitBreaker("onesignal")
        self._lock = threading.Lock()

    def send(
        self,
        account_id: str,
        message: PushMessage,
        phones: Collection[str] = (),
    ) -> str:
        if not self._breaker.allow():
            return FAILED
        body = self.payload(account_id, message, phones)
        try:
            status, answer = self.ask(body)
            if status == 400 and _refuses_level(answer):
                log.warning(
                    "OneSignal refused the interruption level %r; the "
                    "push goes without it.", body.pop(LEVEL, None)
                )
                if REPEAT in body:
                    body[REPEAT] = repeat_key(body[REPEAT], "no level")
                status, answer = self.ask(body)
        except Exception:  # noqa: BLE001 - a push must never break a request
            log.warning("OneSignal could not be reached.", exc_info=True)
            self._breaker.record_failure()
            return FAILED
        if status >= 500:
            self._breaker.record_failure()
        else:
            self._breaker.record_success()
        if status == 200 and answer.get("id"):
            return SENT
        errors = answer.get("errors")
        if status == 200 and errors:
            return NO_DEVICE
        log.warning("OneSignal refused a push: %s %s", status, errors)
        return FAILED

    def _http(self):
        with self._lock:
            if self._client is None:
                import httpx

                self._client = httpx.Client(timeout=10)
            return self._client

    def payload(
        self,
        account_id: str,
        message: PushMessage,
        phones: Collection[str] = (),
    ) -> dict:
        alias = {"external_id": [external_id(account_id)]}
        to = (
            {"include_subscription_ids": sorted(phones)}
            if phones
            else {"include_aliases": alias}
        )
        thread = message.thread or message.kind
        buttons = (
            {"ios_category": message.category} if message.category else {}
        )
        extra = (
            {REPEAT: repeat_key(message.key, account_id)}
            if message.key else {}
        )
        if message.kind in EXPIRING:
            extra["ttl"] = REMINDER_SECONDS
        if message.kind in TIME_SENSITIVE:
            extra["existing_android_channel_id"] = ANDROID_CHANNEL
        return {
            "app_id": self._app_id,
            "target_channel": "push",
            **to,
            "headings": {"en": message.title, "ar": message.title},
            "contents": {"en": message.body, "ar": message.body},
            "data": {"kind": message.kind, **dict(message.target)},
            "ios_sound": NOTIFICATION_SOUND,
            "thread_id": thread,
            "android_group": thread,
            **buttons,
            **extra,
            LEVEL: (
                "time_sensitive"
                if message.kind in TIME_SENSITIVE
                else "active"
            ),
        }

    def ask(self, body: dict) -> tuple[int, dict]:
        response = self._http().post(
            ONESIGNAL_URL,
            json=body,
            headers={"Authorization": f"Key {self._api_key}"},
        )
        try:
            answer = response.json()
        except ValueError:
            answer = {}
        return response.status_code, answer if isinstance(answer, dict) else {}

    def deleted_apps(self, account_id: str) -> set[str]:
        if not self._breaker.allow():
            return set()
        try:
            response = self._http().get(
                ONESIGNAL_USER_URL.format(
                    app_id=self._app_id, account=external_id(account_id)
                ),
                headers={"Authorization": f"Key {self._api_key}"},
            )
        except Exception:  # noqa: BLE001 - a push must never break a request
            log.warning("OneSignal could not be reached.", exc_info=True)
            self._breaker.record_failure()
            return set()
        if response.status_code >= 500:
            self._breaker.record_failure()
            return set()
        self._breaker.record_success()
        if response.status_code != 200:
            return set()
        try:
            phones = response.json().get("subscriptions") or []
        except (ValueError, AttributeError):
            return set()
        return {
            str(phone["id"])
            for phone in phones
            if isinstance(phone, dict)
            and phone.get("id")
            and phone.get("notification_types") == APP_DELETED
        }


def _refuses_level(answer: dict) -> bool:
    return "interruption level" in str(answer.get("errors")).lower()
