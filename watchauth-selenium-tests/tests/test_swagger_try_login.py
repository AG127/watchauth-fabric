"""Exercise Swagger UI 'Try it out' for POST /api/auth/login."""

from __future__ import annotations

import json
import os
import time

import pytest
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait


def _creds():
    user = os.environ.get("WATCHAUTH_SWAGGER_USER", "mfr-qa")
    password = os.environ.get("WATCHAUTH_SWAGGER_PASS", "DemoPass2026!")
    return user, password


def _find_clickable(driver, wait: WebDriverWait, locators: list[tuple[str, str]]):
    last = None
    for how, sel in locators:
        try:
            el = wait.until(EC.element_to_be_clickable((how, sel)))
            return el
        except Exception as e:
            last = e
            continue
    raise last  # type: ignore[misc]


def _find_present(driver, wait: WebDriverWait, locators: list[tuple[str, str]]):
    last = None
    for how, sel in locators:
        try:
            el = wait.until(EC.presence_of_element_located((how, sel)))
            return el
        except Exception as e:
            last = e
            continue
    raise last  # type: ignore[misc]


@pytest.mark.integration
def test_swagger_try_it_out_auth_login(driver, base_url: str):
    """Requires a user that exists in MySQL (defaults: mfr-qa / DemoPass2026!)."""
    user, password = _creds()
    payload = json.dumps({"username": user, "password": password})

    driver.get(f"{base_url}/swagger-ui/index.html")
    wait = WebDriverWait(driver, 30)
    wait.until(EC.presence_of_element_located((By.TAG_NAME, "body")))
    time.sleep(4)
    wait.until(EC.presence_of_element_located((By.CSS_SELECTOR, ".opblock, [class*='opblock']")))

    # Narrow the spec list (Swagger UI filter box)
    for sel in (
        "input[placeholder*='Filter']",
        "input.filter-input",
        ".filter-container input",
        "#swagger-ui input[type='text']",
    ):
        try:
            box = driver.find_element(By.CSS_SELECTOR, sel)
            box.clear()
            box.send_keys("auth/login")
            time.sleep(1.2)
            break
        except Exception:
            continue

    # Expand POST /api/auth/login (DOM differs across Swagger UI builds)
    opened = driver.execute_script(
        """
        const want = '/api/auth/login';
        const sel = '.opblock-summary-path, span[class*="opblock-summary-path"], '
          + '.opblock-summary .opblock-summary-path';
        for (const n of document.querySelectorAll(sel)) {
          if (n.textContent && n.textContent.includes(want)) {
            n.click();
            return 'path-click';
          }
        }
        for (const block of document.querySelectorAll('div.opblock-post, div[class*="opblock-post"]')) {
          if (block.innerText && block.innerText.includes(want)) {
            const sum = block.querySelector('.opblock-summary, button.opblock-summary');
            if (sum) { sum.click(); return 'block-summary-click'; }
          }
        }
        return null;
        """
    )
    assert opened, "Could not find /api/auth/login in Swagger UI (spec loaded?)"
    time.sleep(0.8)

    try_btn = _find_clickable(
        driver,
        wait,
        [
            (By.XPATH, "//div[contains(@class,'opblock-section-request')]//button[contains(., 'Try it out')]"),
            (By.XPATH, "//button[contains(., 'Try it out')]"),
        ],
    )
    driver.execute_script("arguments[0].click();", try_btn)
    time.sleep(0.5)

    body_el = _find_present(
        driver,
        wait,
        [
            (By.CSS_SELECTOR, "textarea.body-param__text"),
            (By.CSS_SELECTOR, "textarea[aria-label='Request body']"),
            (By.CSS_SELECTOR, "div.request-body textarea"),
            (By.XPATH, "//div[contains(@class,'body-param-content')]//textarea"),
        ],
    )
    body_el.click()
    body_el.send_keys(Keys.CONTROL, "a")
    body_el.send_keys(Keys.BACKSPACE)
    body_el.send_keys(payload)

    exec_btn = _find_clickable(
        driver,
        wait,
        [
            (By.XPATH, "//button[contains(., 'Execute')]"),
        ],
    )
    driver.execute_script("arguments[0].click();", exec_btn)

    # Response: expect 200 and JSON containing accessToken
    wait.until(
        EC.presence_of_element_located(
            (
                By.XPATH,
                "//*[contains(@class,'response') or contains(@class,'responses-wrapper')]",
            )
        )
    )
    time.sleep(1.5)
    page = driver.page_source
    assert "200" in page, "Expected HTTP 200 in Swagger response panel"
    assert "accessToken" in page, "Expected accessToken in Swagger response body"
