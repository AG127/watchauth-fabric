"""Selenium UI checks for Swagger UI (springdoc)."""

from __future__ import annotations

import time

from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait


def test_swagger_ui_loads_and_shows_watchauth(driver, base_url: str):
    driver.get(f"{base_url}/swagger-ui/index.html")
    wait = WebDriverWait(driver, 20)
    wait.until(EC.presence_of_element_located((By.TAG_NAME, "body")))
    assert "WatchAuth" in driver.title or "Swagger" in driver.title
    # Wait for main spec to load (springdoc fetches /v3/api-docs)
    time.sleep(2)
    src = driver.page_source
    assert "WatchAuth API" in src or "watchauth" in src.lower()
    assert "/api/auth/register" in src or "auth" in src.lower()
