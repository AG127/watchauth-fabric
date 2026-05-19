# Fabric network, MSPs, and dual-org transfer

This document describes how the Hyperledger Fabric **test network** maps to **organizations (MSPs)**, **channels**, and **certificates**, and how the **dual-org transfer** (seller + receiver must approve) relates to that.

## Test network topology (default)

From `fabric-samples/test-network` after `./network.sh up createChannel`:

| Item | Value |
|------|--------|
| **Channel** | `mychannel` |
| **Orderer** | `orderer.example.com` (Raft), TLS CA under `organizations/ordererOrganizations` |
| **Org1** | **MSP ID:** `Org1MSP` — peers `peer0.org1.example.com:7051`, CA `ca.org1.example.com:7054` |
| **Org2** | **MSP ID:** `Org2MSP` — peers `peer0.org2.example.com:9051`, CA `ca.org2.example.com:8054` |

Crypto material (certificates / private keys) lives under:

- Org1: `test-network/organizations/peerOrganizations/org1.example.com/`
- Org2: `test-network/organizations/peerOrganizations/org2.example.com/`

Typical app user for Org1:

- Cert: `.../users/User1@org1.example.com/msp/signcerts/*.pem`
- Key: `.../users/User1@org1.example.com/msp/keystore/*_sk`

Typical app user for Org2:

- `.../users/User1@org2.example.com/msp/...`

## Chaincode endorsement vs business “both orgs accept”

- **Lifecycle endorsement policy** (set when you deploy `watchauth`) is often something like  
  `OR('Org1MSP.member','Org2MSP.member')` — meaning **either** org’s peers can endorse a transaction so it commits. That is **not** the same as “two companies must agree.”
- **Dual-org transfer** in WatchAuth is enforced **inside chaincode state**: a pending transfer has `sellerTransferConfirmed` and `receiverTransferConfirmed`; **only when both are true** does `currentOwner` change and history append.

So you get **business-level** two-party approval on the **asset record**, independent of whether Fabric’s endorsement policy is OR or AND.

## Mapping demo roles to orgs and backends

| Demo role | Suggested logical `actingAs` id (stored on ledger) | Fabric identity (for real separation) |
|-----------|-----------------------------------------------------|----------------------------------------|
| Manufacturer | e.g. `MFR-DEFAULT` or `MFR-ACME` | Org1 user cert (`User1@org1.example.com`) |
| Distributor | e.g. `DIST-001` | Org2 user cert (`User1@org2.example.com`) |
| Retailer | e.g. `RET-001` | Org1 or Org2 depending on your story |
| End customer | verify only; optional `customerIdHash` on sale | N/A (reads + NFC verify) |

**Single Spring Boot backend (default in this repo)** uses **one** Gateway identity (Org1 `User1` in `application.yml`). All chaincode invokes are signed by that cert. **Logical** parties are still separated using **`actingAs`** and **`currentOwner`** strings that your Flutter app sends.

**Two backends (recommended for a “real” two-org demo):**

1. **Backend A (manufacturer / seller flows)**  
   - `fabric.mspId=Org1MSP`  
   - `fabric.cryptoPath=.../org1.example.com`  
   - Use user `User1@org1.example.com` (already default).

2. **Backend B (distributor / receiver flows)**  
   - `fabric.mspId=Org2MSP`  
   - `fabric.cryptoPath=.../org2.example.com`  
   - Point `fabric.peerEndpoint` at `localhost:9051` (Org2 peer) and set `fabric.overrideAuthority=peer0.org2.example.com`.

Point Flutter (or Postman) at **A** for manufacturer + seller confirm, and **B** for receiver confirm — so **TLS + signing identity** match the org story, while chaincode still validates **`actingAs`** against ledger state.

## Dual-org REST flow (Flutter)

1. **GET** `GET /api/watches/{watchId}` — read `currentOwner` (seller party id).
2. **POST** `POST /api/watches/{watchId}/ownership/dual-org/propose`  
   Body: `{ "newOwner": "DIST-001", "actingAs": "<currentOwner>" }`  
   Sets `pendingTransferTo`, `DELIVERY_PENDING`, both confirmations **false**.
3. **POST** `POST /api/watches/{watchId}/ownership/dual-org/confirm-seller`  
   Body: `{ "actingAs": "<same as currentOwner / seller>" }`
4. **POST** `POST /api/watches/{watchId}/ownership/dual-org/confirm-receiver`  
   Body: `{ "actingAs": "<pendingTransferTo>" }`  
   When both confirmations are true, **in one of these calls** ledger updates ownership and appends history.
5. **GET** `GET /api/watches/{watchId}/ownership/dual-org/status` — JSON `{ pendingTransferTo, sellerConfirmed, receiverConfirmed, currentOwner, ... }` for UI.
6. **Reject:** `POST /api/watches/{watchId}/ownership/reject` with `{ "actingAs": "...", "reason": "..." }` (seller or pending receiver).

**Shortcut:** `POST .../ownership/initiate` is an **alias** for **propose** (same body).

**Immediate transfer** (no dual approval): `POST /api/watches/{watchId}/transfer` with `{ "newOwner", "actingAs" }` — still available for demos that skip dual approval.

## gRPC / TLS

The Java Gateway connects to the peer with **TLS** (peer CA `peers/peer0.org1.example.com/tls/ca.crt`). `fabric.peerEndpoint` and `fabric.overrideAuthority` must match the peer you use (Org1 vs Org2).

## Redeploying chaincode after contract changes

Bump version and sequence, e.g. from `test-network`:

```bash
CC_VERSION=2.1 CC_SEQUENCE=3 ./deploy-chaincode.sh
```

(Adjust numbers to your network’s next sequence.)
