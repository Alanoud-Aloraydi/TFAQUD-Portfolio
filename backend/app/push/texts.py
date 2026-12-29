from app.models.appointment import visit_name
from app.push.time_texts import clock_text, minutes_text


def with_article(name: str | None) -> str:
    value = (name or "").strip()
    if not value or value.startswith("ال"):
        return value
    return f"ال{value}" if _arabic(value[0]) else value


_KNOWN_VISITS = {"طوارئ": "للطوارئ", "أسنان": "للأسنان", "أشعة": "للأشعة"}


def for_visit(visit: str | None) -> str:
    value = (visit or "").strip()
    if not value:
        return ""
    if value in _KNOWN_VISITS:
        return _KNOWN_VISITS[value]
    if value.startswith("ال"):
        return f"لل{value[2:]}"
    return f"ل{value}" if _arabic(value[0]) else f"لـ{value}"


def _arabic(letter: str) -> bool:
    return "ء" <= letter <= "ي"


MISSED_DOSE_TITLE = "جرعة فائتة"

MISSED_MEASUREMENT_TITLE = "قياس فائت"

MISSED_APPOINTMENT_TITLE = "موعد فائت"

READING = {"glucose": "السكر", "blood_pressure": "الضغط"}


def dose_missed_text(
    medicine: str, *, name: str | None, own: bool, patient: str | None
) -> str:
    return (
        f"{greeting(name)}جرعة {medicine}{whose(own, patient)} فاتت، "
        "الأفضل أخذها الآن"
    )


def measurement_missed_text(
    kind: str, *, name: str | None, own: bool, patient: str | None
) -> str:
    reading = READING.get(kind, "الضغط")
    return (
        f"{greeting(name)}قياس {reading}{whose(own, patient)} فات، "
        "الأفضل القياس الآن"
    )


def appointment_missed_text(
    *, name: str | None, own: bool, patient: str | None,
    visit: str | None = None,
) -> str:
    visit = (visit or "").strip()
    if not visit:
        if own:
            return f"{greeting(name)}الموعد فاتك"
        owner = f"موعد {patient}" if patient else "الموعد"
        return f"{greeting(name)}{owner} فات"
    if own:
        return f"{greeting(name)}موعد {visit} فاتك"
    return f"{greeting(name)}موعد {visit}{whose(own, patient)} فات"


def greeting(name: str | None) -> str:
    """«يا لينا، » or nothing without a name"""
    name = (name or "").strip()
    return f"يا {name}، " if name else ""


def whose(own: bool, patient: str | None) -> str:
    """« لـخالد» for everyone but the patient when the name is known"""
    patient = (patient or "").strip()
    return "" if own or not patient else f" لـ{patient}"


UNUSUAL_READING_TITLE = "قياس غير معتاد"

SKIPPED_DOSE_TITLE = "جرعة تم تخطيها"

CANCELLED_APPOINTMENT_TITLE = "موعد تم إلغاؤه"


def reading_unusual_text(
    kind: str, *, name: str | None, own: bool, patient: str | None
) -> str:
    reading = READING.get(kind, "الضغط")
    return (
        f"{greeting(name)}قياس {reading}{whose(own, patient)} "
        "يحتاج انتباهك!"
    )


def dose_skipped_text(
    medicine: str | None, reason: str | None, note: str | None, *,
    name: str | None, own: bool, patient: str | None,
) -> str:
    patient = (patient or "").strip()
    drug = with_article(medicine)
    owner = "دواؤك" if own else f"دواء {patient}" if patient else "دواء"
    subject = f"{owner} {drug}" if drug else (
        "الدواء" if owner == "دواء" else owner
    )
    because = skip_reason_words(reason, note, own=own, patient=patient)
    return f"{greeting(name)}{subject} تم تخطيه{because}"


def skip_reason_words(
    reason: str | None, note: str | None, *, own: bool, patient: str
) -> str:
    if reason == "forgotten":
        who = "نسيانك" if own else f"نسيان {patient}" if patient else ""
        return f" بسبب {who} لأخذه" if who else " بسبب نسيان أخذه"
    if reason == "unavailable":
        to = " لك" if own else f" لـ{patient}" if patient else ""
        return f" بسبب عدم توفر الدواء{to}"
    if reason == "side_effects":
        return " بسبب ظهور أعراض جانبية"
    if reason == "patient_refused":
        who = "رغبتك" if own else f"رغبة {patient}" if patient else "الرغبة"
        return f" بسبب عدم {who} في أخذه"
    if reason == "other":
        typed = (note or "").strip().rstrip(".،!")
        if not typed:
            return ""
        if typed.startswith(("بسبب", "لأن", "لان")):
            return f" {typed}"
        return f" بسبب {typed}"
    return ""


def appointment_cancelled_text(
    visit: str | None, *, name: str | None, own: bool, patient: str | None
) -> str:
    patient = (patient or "").strip()
    owner = "موعدك" if own else f"موعد {patient}" if patient else "الموعد"
    which = for_visit(visit)
    return f"{greeting(name)}{owner}{' ' + which if which else ''} تم إلغاؤه"


DOSE_REMINDER_TITLE = "حان موعد الدواء"

MEASUREMENT_REMINDER_TITLE = "حان وقت القياس"

READINGS = {"glucose": "سكر الدم", "blood_pressure": "ضغط الدم"}


def for_patient(patient: str | None) -> str:
    patient = (patient or "").strip()
    return f" لـ{patient}" if patient else ""


def dose_words(
    medicine: str, name: str | None, patient: str | None
) -> tuple[str, str]:
    body = f"لا ننسى {with_article(medicine)}{for_patient(patient)}"
    return DOSE_REMINDER_TITLE, f"{greeting(name)}{body}"


def measurement_words(
    kind: str, name: str | None, patient: str | None
) -> tuple[str, str]:
    name = (name or "").strip()
    title = MEASUREMENT_REMINDER_TITLE
    if name:
        title = f"{name}، {title}"
    reading = READINGS.get(kind, READINGS["blood_pressure"])
    return title, f"{reading}{for_patient(patient)}"


TOMORROW = "غدًا"

TODAY = "اليوم"

OTHER = "أخرى"


def after(minutes: int) -> str:
    """«بعد ساعة» «بعد 45 دقيقة» «بعد ساعة و5 دقائق»"""
    return f"بعد {minutes_text(minutes)}"


def visit_title(when: str, name: str | None, patient: str | None) -> str:
    patient = (patient or "").strip()
    whose = f"موعد {patient}" if patient else "موعدك"
    return f"{greeting(name)}لا ننسى {whose} {when}"


def visit_body(visit) -> str:
    kind = visit_name(visit.kind, visit.other_text) or OTHER
    clinic = (visit.specialty or "").strip()
    named = f"{kind}، {clinic}" if clinic else kind
    text = f"{named}، الساعة {clock_text(visit.time_of_day)}"
    place = (visit.place or "").strip()
    return f"{text}، {place}" if place else text


def visit_words(
    when: str, body: str, name: str | None, patient: str | None
) -> tuple[str, str]:
    """The title for this person over the visit's own line"""
    return visit_title(when, name, patient), body
