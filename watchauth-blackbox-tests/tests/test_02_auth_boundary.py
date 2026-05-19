"""Boundary values — lengths and special characters (contract + persistence limits)."""

from __future__ import annotations


def test_username_two_character_minimum_practical(http, base_url, default_password: str, unique_suffix: str):
    """Very short but unique username (still >1 char to avoid collisions)."""
    u = f"z{unique_suffix[:8]}"
    r = http.post(
        f"{base_url}/api/auth/register",
        json={"username": u, "password": default_password, "org": "Org1", "role": "customer"},
        timeout=30,
    )
    assert r.status_code == 201, r.text


def test_username_near_max_length_128(http, base_url, default_password: str, unique_suffix: str):
    """DB column username length 128 — fill up to 128 chars."""
    pad_len = 128 - len(unique_suffix) - 1
    u = ("b" * max(pad_len, 1)) + unique_suffix
    u = u[:128]
    r = http.post(
        f"{base_url}/api/auth/register",
        json={"username": u, "password": default_password, "org": "Org1", "role": "customer"},
        timeout=30,
    )
    assert r.status_code == 201, r.text


def test_username_over_128_chars(http, base_url, default_password: str, unique_suffix: str):
    u = ("c" * 120) + unique_suffix + ("x" * 20)
    assert len(u) > 128
    r = http.post(
        f"{base_url}/api/auth/register",
        json={"username": u, "password": default_password, "org": "Org1", "role": "customer"},
        timeout=30,
    )
    assert r.status_code in (400, 500), r.text


def test_password_unicode_and_symbols(http, base_url, unique_suffix: str):
    pwd = "パスw0rd!\"£$%^&*()"
    u = f"bb-unicode-{unique_suffix}"
    r = http.post(
        f"{base_url}/api/auth/register",
        json={"username": u, "password": pwd, "org": "Org1", "role": "customer"},
        timeout=30,
    )
    assert r.status_code == 201, r.text
    lg = http.post(f"{base_url}/api/auth/login", json={"username": u, "password": pwd}, timeout=30)
    assert lg.status_code == 200, lg.text
