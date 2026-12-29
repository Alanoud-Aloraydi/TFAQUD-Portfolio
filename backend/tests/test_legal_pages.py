import pytest

PAGES = {
    "/privacy": "سياسة الخصوصية",
    "/terms": "الشروط والأحكام",
    "/delete-account": "حذف حساب تفقُد",
    "/support": "الدعم والمساعدة",
}


@pytest.mark.parametrize("path,heading", PAGES.items())
def test_each_page_opens_without_signing_in(client, path, heading):
    response = client.get(path)

    page = response.get_data(as_text=True)
    assert response.status_code == 200
    assert response.mimetype == "text/html"
    assert heading in page
    assert 'href="mailto:tafaqod.app@gmail.com"' in page


@pytest.mark.parametrize("service", [
    "Render", "Backblaze", "Brevo", "OneSignal", "Sentry", "Google", "Apple",
])
def test_the_policy_names_every_service_that_receives_data(client, service):
    assert service in client.get("/privacy").get_data(as_text=True)
