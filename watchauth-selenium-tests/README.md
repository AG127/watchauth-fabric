# WatchAuth — Selenium UI / API smoke tests

These tests drive **Chrome** with **Selenium 4** against a running **WatchAuth backend** (default `http://localhost:8080`). They validate:

- `GET /actuator/health`
- `GET /v3/api-docs` (OpenAPI document contains key paths)
- `GET /swagger-ui/index.html` (Swagger UI loads)

They do **not** replace device NFC tests; they give a **repeatable browser-based** check suitable for coursework reports.

## Prerequisites

- Python **3.10+**
- **Google Chrome** installed (Selenium Manager resolves the matching ChromeDriver)
- Backend running: MySQL (`docker compose` in `watchauth-backend`) + `.\run-dev.ps1`

## Install

```powershell
cd C:\Users\prath\Downloads\fabric-samples\watchauth-selenium-tests
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## Run tests + HTML report (for your project submission)

```powershell
cd C:\Users\prath\Downloads\fabric-samples\watchauth-selenium-tests
.\.venv\Scripts\Activate.ps1
New-Item -ItemType Directory -Force reports | Out-Null
pytest tests -v --html=reports/selenium-report.html --self-contained-html
```

Open `reports/selenium-report.html` in a browser and attach it to your project report.

### Environment variables

| Variable | Default | Meaning |
|----------|---------|---------|
| `WATCHAUTH_BASE_URL` | `http://localhost:8080` | Backend origin (no trailing slash) |
| `SELENIUM_HEADLESS` | `1` | Set `0` to watch the browser |
| `WATCHAUTH_SWAGGER_USER` | `mfr-qa` | Username for Swagger **Try it out** on `POST /api/auth/login` |
| `WATCHAUTH_SWAGGER_PASS` | `DemoPass2026!` | Password for that user (must exist in DB) |

### Swagger “Try it out” test

`tests/test_swagger_try_login.py` drives Swagger UI: expand **Auth** → **POST /api/auth/login** → **Try it out** → **Execute**, then checks the page shows **200** and **`accessToken`**.

## Project report text

Copy sections from `docs/SELENIUM_PROJECT_REPORT_TEMPLATE.md` into your main report and paste the pytest summary + attach `reports/selenium-report.html`.
