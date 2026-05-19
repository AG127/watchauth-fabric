# Selenium test report — WatchAuth (template for coursework)

**Project:** WatchAuth (Hyperledger Fabric + Spring Boot + Flutter)  
**Test automation:** Selenium 4 + pytest + pytest-html  
**Scope of this suite:** Browser-accessible API surfaces — **Swagger UI**, **OpenAPI JSON**, **Actuator health** (backend must be running).

---

## 1. Test environment

| Item | Value |
|------|--------|
| Date | _YYYY-MM-DD_ |
| OS | _e.g. Windows 11_ |
| Browser | Google Chrome (_version_) |
| Selenium | 4.x (via `selenium` Python package) |
| Backend base URL | _e.g. http://localhost:8080_ |
| Backend build | _e.g. watchauth-backend 1.0.0_ |

**Preconditions**

- Docker: Fabric test network + chaincode (if exercising ledger-backed flows elsewhere)
- MySQL: `watchauth-backend/docker-compose.mysql.yml` running
- Spring Boot: `watchauth-backend` running on port 8080

---

## 2. Objectives

- Confirm the API is **reachable** and **healthy**.
- Confirm the **OpenAPI document** exposes critical endpoints (login, NFC verify).
- Confirm **Swagger UI** loads for manual exploration and API integration testing.

---

## 3. Test cases executed (automated)

| ID | Name | Steps (summary) | Expected | Actual | Result |
|----|------|-----------------|----------|--------|--------|
| TC-S01 | Health check | Open `GET /actuator/health` in browser context | JSON `status: UP` | _paste_ | _Pass/Fail_ |
| TC-S02 | OpenAPI document | Open `GET /v3/api-docs` | Valid OpenAPI; paths include `/api/auth/login`, `/api/nfc/verify` | _paste_ | _Pass/Fail_ |
| TC-S03 | Swagger UI | Open `/swagger-ui/index.html` | Page loads; spec visible | _paste_ | _Pass/Fail_ |
| TC-S04 | Swagger Try it out — Login | Filter `auth/login` → expand `POST /api/auth/login` → **Try it out** → body `{"username","password"}` → **Execute** | Response shows **200** and JSON includes `accessToken` | _paste_ | _Pass/Fail_ |

---

## 4. EvidenceAttach:

- `watchauth-selenium-tests/reports/selenium-report.html` (pytest-html output)
- Screenshot(s) of Swagger UI (optional)

**Console summary (paste from terminal):**

```
(paste pytest output here)
```

---

## 5. Limitations (honest scope for markers)

- This suite does **not** automate **Flutter mobile NFC** (requires device/emulator + Appium or manual QA).
- Full NFC tap/replay flows are validated separately via **API/integration** tests or manual device tests.

---

## 6. Known issues observed during broader QA (optional)

- `POST /api/auth/register` with `{}` may return **500** instead of **400** for validation (server-side error mapping).

---

## 7. Conclusion

_2–3 sentences: whether the automated Selenium smoke tests passed, what they prove about deployability/API discoverability, and what remains for on-device NFC testing._
