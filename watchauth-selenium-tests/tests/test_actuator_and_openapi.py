"""Selenium checks for health and OpenAPI document (no JWT required)."""

from __future__ import annotations

import json

from selenium.webdriver.common.by import By


def test_actuator_health_shows_up(driver, base_url: str):
    driver.get(f"{base_url}/actuator/health")
    body = driver.find_element(By.TAG_NAME, "body").text
    data = json.loads(body)
    assert data.get("status") == "UP"


def test_openapi_json_loads(driver, base_url: str):
    driver.get(f"{base_url}/v3/api-docs")
    body = driver.find_element(By.TAG_NAME, "body").text
    doc = json.loads(body)
    assert doc.get("openapi") or doc.get("swagger")
    assert "paths" in doc
    paths = doc["paths"]
    assert "/api/auth/login" in paths
    assert "/api/nfc/verify" in paths
