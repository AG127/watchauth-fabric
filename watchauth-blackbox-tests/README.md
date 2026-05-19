# WatchAuth — black-box API test pack

Automated **black-box** tests (HTTP contract only): equivalence/boundary, negative cases, role matrix, state lifecycle, light perf/security/reliability.

## Prerequisites

- Backend: `http://localhost:8080` (MySQL + `watchauth-backend`)
- For **`@pytest.mark.state`**: Fabric network + `watchauth` chaincode deployed (mint/bind/verify hits the ledger)

## Setup

```powershell
cd C:\Users\prath\Downloads\fabric-samples\watchauth-blackbox-tests
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## Run everything + HTML report

```powershell
New-Item -ItemType Directory -Force reports | Out-Null
python -m pytest tests -v --html=reports/blackbox-report.html --self-contained-html
```

## Run subsets

```powershell
# Skip heavy ledger test
python -m pytest tests -v -m "not state"

# Only lifecycle
python -m pytest tests -v -m state
```

## Environment

| Variable | Default |
|----------|---------|
| `WATCHAUTH_BASE_URL` | `http://localhost:8080` |
| `WATCHAUTH_TEST_PASSWORD` | `DemoPass2026!` |

## Written report for coursework

See `docs/BLACK_BOX_TEST_REPORT.md` and attach `reports/blackbox-report.html`.
