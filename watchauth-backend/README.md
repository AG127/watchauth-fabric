## WatchAuth Backend (Spring Boot + Fabric Gateway)

### Prerequisites

- Java 17
- Maven 3.9+
- Existing Fabric test network from `fabric-samples/test-network` with:
  - channel `mychannel`
  - Org1 crypto under `organizations/peerOrganizations/org1.example.com`

### 1. Start / Restart Fabric Test Network

From `fabric-samples/test-network`:

```bash
./network.sh down
./network.sh up createChannel
```

### 2. Deploy Java Chaincode (WatchContract)

The Java chaincode project is in `../watchauth-chaincode-java`.

From `fabric-samples/test-network`:

```bash
chmod +x deploy-chaincode.sh
# After upgrading chaincode logic, bump version and sequence, e.g.:
# CC_VERSION=2.0 CC_SEQUENCE=2 ./deploy-chaincode.sh
./deploy-chaincode.sh
```

This deploys chaincode named `watchauth` to channel `mychannel` with endorsement policy:

`OR('Org1MSP.member','Org2MSP.member')`

**Note:** Asset creation (`mintWatch` / `createWatchAsset`) is restricted on-chain to **Org1MSP** (manufacturer demo org). The backend uses the Org1 user identity from `fabric.cryptoPath`.

### 3. Build and Run Spring Boot Backend

From `fabric-samples/watchauth-backend`:

```bash
mvn -DskipTests package
java -jar target/watchauth-backend-1.0.0.jar
```

Backend defaults (see `src/main/resources/application.yml`):

- Port: `8080`
- Fabric channel: `mychannel`
- Chaincode: `watchauth`
- Org MSP: `Org1MSP`

### Optional: ngrok (Android / remote clients)

You can expose `localhost:8080` without LAN IPs or `10.0.2.2`:

1. Install [ngrok](https://ngrok.com/download) and sign in (`ngrok config add-authtoken …` once).
2. Run the backend, then in another terminal: `ngrok http 8080`
3. Use the printed **https://…ngrok…** URL as the Flutter API base URL (HTTPS avoids most Android cleartext issues).

The URL changes on each run on the free tier unless you use a reserved domain. Only the REST API is tunneled; Fabric peers still run on your machine.

### 4. Authentication

- **Recommended:** `POST /api/auth/register` then `POST /api/auth/login` to obtain `accessToken` and `refreshToken`.
- `POST /api/auth/refresh` with `{ "refreshToken": "..." }` issues new tokens.
- All `/api/**` routes except `/api/auth/**` require:

```text
Authorization: Bearer <access-token>
```

Access tokens are HS256-signed using `security.jwt.secret` (see `application.yml`).

### 5. Quick test

```bash
chmod +x test-api.sh
./test-api.sh
```

### 6. REST surface (summary)

Base URL: `http://localhost:8080`

| Area | Method | Path |
|------|--------|------|
| Auth | POST | `/api/auth/register`, `/api/auth/login`, `/api/auth/refresh` |
| Core | POST | `/api/watches/mint`, `/api/watches/create` |
| Core | GET | `/api/watches`, `/api/watches/{id}`, `/api/watches/{id}/exists` |
| History | GET | `/api/watches/{id}/ledger-history` (Fabric key history JSON) |
| Metadata | PATCH | `/api/watches/{id}/metadata` |
| Ownership | POST | `/api/watches/{id}/ownership/dual-org/propose`, `/dual-org/confirm-seller`, `/dual-org/confirm-receiver`, `/ownership/reject` |
| Ownership | GET | `/api/watches/{id}/ownership/dual-org/status` |
| Ownership | POST | `/api/watches/{id}/ownership/initiate` (alias for **propose**) |
| Ownership | POST | `/api/watches/{id}/transfer` (immediate transfer, skips dual approval) |
| Ownership | GET | `/api/watches/{id}/validate-transfer` |
| Sale | POST | `/api/watches/{id}/sold` |
| Supply chain | PATCH | `/api/watches/{id}/supply-chain-status` body `{"status":"SHIPPED"}` |
| Packaging | POST | `/api/watches/{id}/package/sealed`, `/package/opened` |
| Risk | POST | `/api/watches/{id}/flag-suspicious`, `/deactivate` |
| NFC | POST | `/api/watches/{id}/nfc/binding`, `/api/verify`, `/api/verify-tap` |
| NFC | POST | `/api/nfc/validate-sun` |
| NFC | GET | `/api/nfc/replay-check/{watchId}?proposedCounter=` |
| NFC | POST | `/api/watches/{id}/verification-event` |
| QR | POST | `/api/watches/{id}/qr/generate`, `/qr/bind`, `/qr/reissue` |
| QR | POST | `/api/qr/verify` |
| Identity | GET | `/api/identity/invoker`, `/msp`, `/assert-role/{role}`, `/can-create-asset`, `/can-transfer/{watchId}` |
| Admin | GET | `/api/admin/assets/by-status`, `/verification/anomalies`, `/transfers/audit`, `/search`, `/metrics/dashboard` |

Fabric writes use the Gateway `submitTransaction` path, which waits for commit status per SDK defaults. Domain events are logged after successful commits (`DomainLedgerEvent`).

Fabric gateway errors are mapped to HTTP 502 with a structured JSON body (`ApiExceptionHandler`).

### 7. MSPs, channels, and dual-org transfer

See **[docs/FABRIC_MSPS_AND_DUAL_TRANSFER.md](docs/FABRIC_MSPS_AND_DUAL_TRANSFER.md)** for Org1/Org2 MSP IDs, peer endpoints, certificate paths, and how to run **two backends** (Org1 + Org2) so seller and receiver confirmations use different Fabric identities while chaincode enforces **both** logical approvals before updating `currentOwner`.
