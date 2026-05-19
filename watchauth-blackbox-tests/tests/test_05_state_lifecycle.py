"""State-based: mint → NFC bind → verify (ledger-backed happy path)."""

from __future__ import annotations

import pytest

from bb_helpers import register_and_login


@pytest.mark.state
def test_mint_bind_verify_authentic(http, base_url, default_password: str, unique_suffix: str):
    mfr_user = f"bb-st-mfr-{unique_suffix}"
    cust_user = f"bb-st-cust-{unique_suffix}"
    register_and_login(http, base_url, mfr_user, default_password, "Org1", "manufacturer")
    register_and_login(http, base_url, cust_user, default_password, "Org1", "customer")

    mfr_tok = http.post(
        f"{base_url}/api/auth/login",
        json={"username": mfr_user, "password": default_password},
        timeout=30,
    ).json()["accessToken"]
    cust_tok = http.post(
        f"{base_url}/api/auth/login",
        json={"username": cust_user, "password": default_password},
        timeout=30,
    ).json()["accessToken"]

    nfc_hash = "a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456"
    mint = http.post(
        f"{base_url}/api/watches/mint",
        headers={"Authorization": f"Bearer {mfr_tok}"},
        json={"serialNo": f"SN-ST-{unique_suffix}", "model": "BB-STATE", "nfcHash": nfc_hash},
        timeout=120,
    )
    assert mint.status_code == 201, mint.text
    watch_id = mint.json()["watchId"]
    tag = f"TAG-ST-{unique_suffix}"
    bind = http.post(
        f"{base_url}/api/watches/{watch_id}/nfc/binding",
        headers={"Authorization": f"Bearer {mfr_tok}"},
        json={"nfcTagRef": tag, "nfcHash": nfc_hash},
        timeout=120,
    )
    assert bind.status_code == 200, bind.text

    ver = http.post(
        f"{base_url}/api/nfc/verify",
        headers={"Authorization": f"Bearer {cust_tok}"},
        json={"tagId": tag, "userRole": "CUSTOMER"},
        timeout=120,
    )
    assert ver.status_code == 200, ver.text
    assert ver.json().get("status") == "AUTHENTIC"
