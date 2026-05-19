"""Shared HTTP helpers for black-box tests."""

from __future__ import annotations

import requests


def register_and_login(
    http: requests.Session,
    base_url: str,
    username: str,
    password: str,
    org: str,
    role: str,
) -> dict:
    rr = http.post(
        f"{base_url}/api/auth/register",
        json={"username": username, "password": password, "org": org, "role": role},
        timeout=30,
    )
    assert rr.status_code == 201, f"register failed: {rr.status_code} {rr.text}"
    lr = http.post(
        f"{base_url}/api/auth/login",
        json={"username": username, "password": password},
        timeout=30,
    )
    lr.raise_for_status()
    return lr.json()
