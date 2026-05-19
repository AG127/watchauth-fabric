"""Negative tests — malformed payloads and wrong content types."""


def test_login_wrong_content_type(http, base_url):
    r = http.post(
        f"{base_url}/api/auth/login",
        data="not-json",
        headers={"Content-Type": "text/plain"},
        timeout=30,
    )
    assert r.status_code in (400, 415, 500), r.text


def test_login_malformed_json(http, base_url):
    r = http.post(
        f"{base_url}/api/auth/login",
        data="{username:broken",
        headers={"Content-Type": "application/json"},
        timeout=30,
    )
    assert r.status_code in (400, 500), r.text


def test_verify_missing_bearer(http, base_url):
    r = http.get(f"{base_url}/api/watches", timeout=30)
    assert r.status_code == 401
