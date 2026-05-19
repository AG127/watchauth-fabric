"""Equivalence partitioning — representative auth inputs (black-box)."""

from __future__ import annotations


def test_login_valid_partition(http, base_url, manufacturer_token: str):
    """Valid bearer obtained via manufacturer fixture implies login path works."""
    assert manufacturer_token and len(manufacturer_token) > 20


def test_login_invalid_password_partition(http, base_url, default_password: str, unique_suffix: str):
    from bb_helpers import register_and_login

    u = f"bb-eq-{unique_suffix}"
    register_and_login(http, base_url, u, default_password, "Org1", "retailer")
    r = http.post(
        f"{base_url}/api/auth/login",
        json={"username": u, "password": "wrong-password-xyz"},
        timeout=30,
    )
    assert r.status_code == 401


def test_register_duplicate_partition(http, base_url, default_password: str, unique_suffix: str):
    """Same username twice → second should fail (4xx)."""
    body = {
        "username": f"bb-dup-{unique_suffix}",
        "password": default_password,
        "org": "Org1",
        "role": "customer",
    }
    a = http.post(f"{base_url}/api/auth/register", json=body, timeout=30)
    assert a.status_code == 201
    b = http.post(f"{base_url}/api/auth/register", json=body, timeout=30)
    assert b.status_code == 400
