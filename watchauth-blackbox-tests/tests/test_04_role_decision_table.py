"""Decision-table style checks: role × endpoint (NFC verify)."""

from __future__ import annotations

import pytest


@pytest.mark.parametrize(
    "fixture_name,role_header,expect",
    [
        ("manufacturer_token", "MANUFACTURER", 200),
        ("customer_token", "CUSTOMER", 200),
        ("distributor_token", "DISTRIBUTOR", 403),
        ("retailer_token", "RETAILER", 403),
    ],
)
def test_nfc_verify_role_matrix(
    http,
    base_url,
    request,
    unique_suffix: str,
    fixture_name: str,
    role_header: str,
    expect: int,
):
    token = request.getfixturevalue(fixture_name)
    r = http.post(
        f"{base_url}/api/nfc/verify",
        headers={"Authorization": f"Bearer {token}"},
        json={"tagId": f"TAG-NONEXIST-{unique_suffix}", "userRole": role_header},
        timeout=60,
    )
    assert r.status_code == expect, r.text
