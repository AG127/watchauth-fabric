"""Shared fixtures for WatchAuth Selenium tests."""

from __future__ import annotations

import os
import urllib.error
import urllib.request

import pytest
from selenium import webdriver
from selenium.webdriver.chrome.options import Options as ChromeOptions


def _base_url() -> str:
    return os.environ.get("WATCHAUTH_BASE_URL", "http://localhost:8080").rstrip("/")


def _backend_reachable() -> bool:
    try:
        urllib.request.urlopen(_base_url() + "/actuator/health", timeout=3)
        return True
    except (urllib.error.URLError, OSError):
        return False


@pytest.fixture(scope="session")
def base_url() -> str:
    return _base_url()


@pytest.fixture(scope="session")
def require_backend(base_url: str):
    if not _backend_reachable():
        pytest.skip(
            f"Backend not reachable at {base_url} (start MySQL + watchauth-backend first)."
        )


@pytest.fixture
def driver(require_backend):
    opts = ChromeOptions()
    if os.environ.get("SELENIUM_HEADLESS", "1") not in ("0", "false", "False"):
        opts.add_argument("--headless=new")
    opts.add_argument("--disable-gpu")
    opts.add_argument("--window-size=1400,900")
    opts.add_argument("--no-sandbox")
    opts.add_argument("--disable-dev-shm-usage")

    wd = webdriver.Chrome(options=opts)
    wd.set_page_load_timeout(30)
    try:
        yield wd
    finally:
        wd.quit()
