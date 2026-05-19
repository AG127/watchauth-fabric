"""Light performance / concurrency smoke (not a full load test)."""

from __future__ import annotations

import concurrent.futures

import pytest


@pytest.mark.perf
def test_concurrent_health_checks(http, base_url):
    def one():
        return http.get(f"{base_url}/actuator/health", timeout=10)

    with concurrent.futures.ThreadPoolExecutor(max_workers=25) as ex:
        futs = [ex.submit(one) for _ in range(40)]
        codes = [f.result().status_code for f in concurrent.futures.as_completed(futs)]
    assert all(c == 200 for c in codes), codes


@pytest.mark.perf
def test_rapid_login_same_user(http, base_url, default_password: str, unique_suffix: str):
    from bb_helpers import register_and_login

    u = f"bb-perf-{unique_suffix}"
    register_and_login(http, base_url, u, default_password, "Org1", "customer")

    def hit():
        return http.post(
            f"{base_url}/api/auth/login",
            json={"username": u, "password": default_password},
            timeout=30,
        ).status_code

    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as ex:
        codes = list(ex.map(lambda _: hit(), range(20)))
    assert all(c == 200 for c in codes)
