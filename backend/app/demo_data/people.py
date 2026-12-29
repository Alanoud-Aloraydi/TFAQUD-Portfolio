from datetime import date


# Nobody receives mail at example.com
DEMO_ACCOUNTS = (
    ("lina", "لينا", "العتيبي", "لينا", date(1994, 3, 12), "الرياض"),
    ("sara", "سارة", "القحطاني", "سارة", date(1990, 9, 2), "جدة"),
    ("khaled", "خالد", "العتيبي", "خالد", date(1952, 6, 1), "الرياض"),
)


def demo_email(name: str) -> str:
    return f"{name}@example.com"


DEMO_EMAILS = tuple(demo_email(name) for name, *_ in DEMO_ACCOUNTS)

REQUEST_DEMO_EMAIL = demo_email("fahad")

INVITED_EMAIL = demo_email("reem")

SIGN_IN_DEMO_EMAILS = (*DEMO_EMAILS, REQUEST_DEMO_EMAIL)
