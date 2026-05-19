"""Non-destructive security smoke (authN/authZ behaviour only)."""

from __future__ import annotations

import pytest


@pytest.mark.security
def test_protected_route_rejects_missing_token(http, base_url):
    r = http.post(
        f"{base_url}/api/nfc/verify",
        json={"tagId": "x", "userRole": "CUSTOMER"},
        timeout=30,
    )
    assert r.status_code == 401


@pytest.mark.security
def test_protected_route_rejects_garbage_bearer(http, base_url):
    r = http.get(
        f"{base_url}/api/watches",
        headers={"Authorization": "Bearer not.a.valid.jwt"},
        timeout=30,
    )
    assert r.status_code == 401


@pytest.mark.security
def test_customer_cannot_use_manufacturer_role_in_body(http, base_url, customer_token: str):
    """userRole must match JWT role — server should deny."""
    r = http.post(
        f"{base_url}/api/nfc/verify",
        headers={"Authorization": f"Bearer {customer_token}"},
        json={"tagId": "TAG-X", "userRole": "MANUFACTURER"},
        timeout=30,
    )
    assert r.status_code == 403
