"""Black-box API tests for WatchAuth (no knowledge of Java internals — HTTP contract only)."""

from __future__ import annotations

import os
import uuid

import pytest
import requests

from bb_helpers import register_and_login


def _base_url() -> str:
    return os.environ.get("WATCHAUTH_BASE_URL", "http://localhost:8080").rstrip("/")


def _default_password() -> str:
    return os.environ.get("WATCHAUTH_TEST_PASSWORD", "DemoPass2026!")


@pytest.fixture(scope="session")
def base_url() -> str:
    return _base_url()


@pytest.fixture(scope="session")
def default_password() -> str:
    return _default_password()


@pytest.fixture(scope="session")
def backend_reachable(base_url: str) -> bool:
    try:
        r = requests.get(f"{base_url}/actuator/health", timeout=3)
        return r.status_code == 200 and r.json().get("status") == "UP"
    except (requests.RequestException, ValueError):
        return False


@pytest.fixture(scope="session")
def require_backend(backend_reachable: bool, base_url: str):
    if not backend_reachable:
        pytest.skip(f"Backend not reachable at {base_url}")


@pytest.fixture
def http(require_backend, base_url: str) -> requests.Session:
    s = requests.Session()
    s.headers.update({"Accept": "application/json"})
    return s


@pytest.fixture
def unique_suffix() -> str:
    return uuid.uuid4().hex[:10]


@pytest.fixture
def manufacturer_token(http: requests.Session, base_url: str, default_password: str, unique_suffix: str) -> str:
    u = f"bb-mfr-{unique_suffix}"
    tok = register_and_login(http, base_url, u, default_password, "Org1", "manufacturer")
    return tok["accessToken"]


@pytest.fixture
def customer_token(http: requests.Session, base_url: str, default_password: str, unique_suffix: str) -> str:
    u = f"bb-cust-{unique_suffix}"
    tok = register_and_login(http, base_url, u, default_password, "Org1", "customer")
    return tok["accessToken"]


@pytest.fixture
def distributor_token(http: requests.Session, base_url: str, default_password: str, unique_suffix: str) -> str:
    u = f"bb-dist-{unique_suffix}"
    tok = register_and_login(http, base_url, u, default_password, "Org1", "distributor")
    return tok["accessToken"]


@pytest.fixture
def retailer_token(http: requests.Session, base_url: str, default_password: str, unique_suffix: str) -> str:
    u = f"bb-ret-{unique_suffix}"
    tok = register_and_login(http, base_url, u, default_password, "Org1", "retailer")
    return tok["accessToken"]


@pytest.fixture
def auth_headers(manufacturer_token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {manufacturer_token}"}
