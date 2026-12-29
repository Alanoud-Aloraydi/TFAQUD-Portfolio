_HTML = """<!DOCTYPE html>
<html lang="ar" dir="rtl"><body style="margin:0;background:#faf8fd">
<div style="max-width:420px;margin:0 auto;padding:32px 20px;color:#2b2340;
font:17px/1.8 'Segoe UI',Tahoma,sans-serif;text-align:center">
<p>رمز دخولك لتفقُد</p>
<p dir="ltr" style="font-size:34px;font-weight:700;letter-spacing:8px;
background:#efeaf8;border-radius:14px;padding:14px">{code}</p>
<p>الرمز صالح لمدة {minutes} دقائق. لا تعطيه أحد.</p>
<p style="color:#6b6280;font-size:14px">
إذا ما طلبت الرمز، تجاهل هذي الرسالة.</p>
</div></body></html>"""

_TEXT = """رمز دخولك لتفقُد: {code}

الرمز صالح لمدة {minutes} دقائق. لا تعطيه أحد.
إذا ما طلبت الرمز، تجاهل هذي الرسالة.
"""


def code_email(code: str, minutes: int) -> dict[str, str]:
    """The subject and both bodies of the email that carries a code"""
    values = {"code": code, "minutes": minutes}
    return {
        "subject": f"رمز دخولك لتفقُد: {code}",
        "text": _TEXT.format(**values),
        "html": _HTML.format(**values),
    }
