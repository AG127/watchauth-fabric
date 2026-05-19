# Black-box test report — WatchAuth

**Type:** Specification-based / black-box (no code inspection required to design tests).  
**Automation:** Python, `pytest`, `requests`.  
**Optional UI automation:** See `watchauth-selenium-tests/` (Selenium + Swagger UI).

---

## 1. Scope

| Category | Automated in `watchauth-blackbox-tests` | Manual / other |
|----------|----------------------------------------|----------------|
| Equivalence partitioning | Yes (`test_01_*`) | — |
| Boundary values | Yes (`test_02_*`) | Extreme edge cases (DB collation) |
| Decision table / combinatorial | Partial (`test_04_*` role × NFC verify) | Full matrix for every endpoint |
| State-based (ledger + DB) | Yes (`test_05_*`, needs Fabric) | Transfer/sold/deactivate variants |
| Negative testing | Yes (`test_03_*`, `test_09_*`) | Fuzzing, long-running abuse |
| Security | Light smoke (`test_07_*`) | Full OWASP / pentest engagement |
| Performance / load | Smoke only (`test_06_*`) | k6/JMeter sustained load |
| Reliability | Basic (`test_08_*`) | Chaos / network partition |
| Compatibility | Checklist | `docs/MANUAL_COMPATIBILITY_AND_UX_CHECKLIST.md` |
| Accessibility / i18n | Checklist | Manual or axe/Lighthouse |
| Usability | Checklist | User studies, SUS |

---

## 2. Environment

Fill before submission:

| Field | Value |
|------|--------|
| Date | |
| `WATCHAUTH_BASE_URL` | |
| Fabric / chaincode | Yes / No |
| MySQL | Yes / No |
| Tester | |

---

## 3. Automated test inventory

| File | Technique |
|------|-----------|
| `tests/test_01_auth_equivalence.py` | Equivalence classes (valid login path, wrong password, duplicate register) |
| `tests/test_02_auth_boundary.py` | Length / charset boundaries |
| `tests/test_03_negative_http.py` | Wrong content-type, malformed JSON, missing auth |
| `tests/test_04_role_decision_table.py` | Role × `/api/nfc/verify` |
| `tests/test_05_state_lifecycle.py` | State machine: mint → bind → verify |
| `tests/test_06_performance_smoke.py` | Concurrent health + concurrent login |
| `tests/test_07_security_smoke.py` | Missing token, garbage JWT, role mismatch body |
| `tests/test_08_reliability_smoke.py` | Repeated health |
| `tests/test_09_contract_surprises.py` | Documents actual status codes for tricky payloads |
| `tests/test_10_scope_matrix.py` | Declares out-of-band scope explicitly |

---

## 4. How to generate evidence

From repo root:

```powershell
cd C:\Users\prath\Downloads\fabric-samples\watchauth-blackbox-tests
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
New-Item -ItemType Directory -Force reports | Out-Null
python -m pytest tests -v --html=reports/blackbox-report.html --self-contained-html
```

**Attach:** `reports/blackbox-report.html`  
**Paste:** terminal summary (last ~30 lines) below.

```
(paste pytest output here)
```

---

## 5. Interpretation for markers

- This pack **does not** replace **device NFC** testing or a **full security audit**.
- **Performance** numbers are **not** benchmarks — only sanity under light concurrency.
- **State test** requires a working Fabric deployment; if skipped, note “environment not available”.

---

## 6. Sign-off

| Role | Name | Signature / Date |
|------|------|-------------------|
| Prepared by | | |
| Reviewed by | | |
