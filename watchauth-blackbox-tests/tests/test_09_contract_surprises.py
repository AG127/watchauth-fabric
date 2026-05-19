"""Document actual behaviour for tricky contracts (for report appendix)."""


def test_register_empty_json_documents_status(http, base_url):
    r = http.post(f"{base_url}/api/auth/register", json={}, timeout=30)
    # Many apps return 400; this stack may return 500 — both are test outcomes to report.
    assert r.status_code in (400, 500), r.text


def test_verify_requires_nonce_documents_status(http, base_url, manufacturer_token: str):
    r = http.post(
        f"{base_url}/api/verify",
        headers={"Authorization": f"Bearer {manufacturer_token}"},
        json={"watchId": "00000000-0000-0000-0000-000000000000", "nfcResponse": "ab", "phoneId": "t"},
        timeout=60,
    )
    assert r.status_code in (400, 500), r.text
