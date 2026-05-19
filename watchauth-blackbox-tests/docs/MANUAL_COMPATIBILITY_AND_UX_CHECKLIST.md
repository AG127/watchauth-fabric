# Manual checklist — compatibility, accessibility, usability (black-box)

Use this when automation cannot replace real users/devices.

## Compatibility

| Area | Cases | Pass/Fail | Notes |
|------|--------|-----------|--------|
| Browsers | Latest Chrome, Edge, Firefox — open Swagger UI | | |
| Flutter | Android device, iOS device, Windows desktop | | |
| API clients | Postman, curl, app | | |

## Accessibility (if web UI in scope)

| Check | Pass/Fail |
|-------|-----------|
| Keyboard navigation on Swagger UI | |
| Focus visible on controls | |
| Run Lighthouse / axe on target page (optional) | |

## Usability / onboarding

| Check | Pass/Fail |
|-------|-----------|
| Error messages understandable (login failure) | |
| NFC “fake vs authentic” copy clear | |
| Retry path after network error | |

## NFC hardware (device)

| Check | Pass/Fail |
|-------|-----------|
| NFC off → user prompted | |
| Tag not registered → counterfeit path | |
| Registered tag → authentic path | |
