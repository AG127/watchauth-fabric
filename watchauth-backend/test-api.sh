#!/bin/bash
# Quick API test: register, login, then exercise watch + verify flows.
# Usage: ./test-api.sh
# Requires: backend on localhost:8080 (or set BASE_URL), Fabric + chaincode deployed.
#
#   BASE_URL=http://localhost:8081/api ./test-api.sh
#   DEBUG=1 ./test-api.sh   # verbose curl for registration/login
#
# Register returns 201 + JSON { username, org, role } — not a JWT. Use POST /auth/login for tokens.
#
# Manual curl (debug blank-role issues): always send Content-Type + org + role:
#   curl -sS -X POST http://localhost:8080/api/auth/register \
#     -H "Content-Type: application/json" \
#     -d '{"username":"manufacturer1","password":"pass123","org":"Org1","role":"manufacturer"}' | jq .
#   curl -sS -X POST http://localhost:8080/api/auth/register \
#     -H "Content-Type: application/json" \
#     -d '{"username":"distributor1","password":"pass123","org":"Org1","role":"distributor"}' | jq .
# Empty role should 400/500 validation:
#   curl -sS -w "\n%{http_code}\n" -X POST http://localhost:8080/api/auth/register \
#     -H "Content-Type: application/json" \
#     -d '{"username":"test","password":"pass","org":"Org1","role":""}' | jq .

set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8080/api}"
SUFFIX="$(date +%s)"
USER="demo-${SUFFIX}"
PASS="demo-pass"

die() { echo "$*" >&2; exit 1; }

curl_post_json() {
  local url="$1" data="$2"
  if [ "${DEBUG:-0}" = "1" ]; then
    curl -sS -v --connect-timeout 5 --max-time 60 -X POST "$url" \
      -H "Content-Type: application/json" \
      -d "$data" \
      -w "\n%{http_code}"
  else
    curl -sS --connect-timeout 5 --max-time 60 -X POST "$url" \
      -H "Content-Type: application/json" \
      -d "$data" \
      -w "\n%{http_code}"
  fi
}

register_user() {
  local label="$1" username="$2" role="$3"
  local raw http body
  raw=$(curl_post_json "$BASE_URL/auth/register" \
    "{\"username\":\"$username\",\"password\":\"$PASS\",\"org\":\"Org1\",\"role\":\"$role\"}") \
    || die "curl could not reach $BASE_URL/auth/register — is Spring Boot running? (cd watchauth-backend && ./run-dev.sh)"
  http=$(echo "$raw" | tail -n1)
  body=$(echo "$raw" | sed '$d')
  if [ "$http" != "201" ]; then
    echo "Register failed ($label): HTTP $http" >&2
    echo "$body" >&2
    die "Expected HTTP 201 from POST /auth/register for $username ($role)."
  fi
  echo "$body"
}

echo "=== 0. Register (explicit calls — no username:role parse loop) BASE_URL=$BASE_URL ==="
# Separate registrations; each body includes org + role (required by AuthDtos.RegisterRequest).
register_user "manufacturer" "$USER" "manufacturer" | python3 -m json.tool
register_user "distributor" "dist-${SUFFIX}" "distributor" >/dev/null
register_user "retailer" "ret-${SUFFIX}" "retailer" >/dev/null
echo "Registered: $USER (manufacturer), dist-${SUFFIX}, ret-${SUFFIX}"

echo ""
echo "=== 0b. Login ==="
LOG_RAW=$(curl_post_json "$BASE_URL/auth/login" \
  "{\"username\":\"$USER\",\"password\":\"$PASS\"}") \
  || die "curl failed on login."

LOG_HTTP=$(echo "$LOG_RAW" | tail -n1)
LOG_BODY=$(echo "$LOG_RAW" | sed '$d')
if [ "$LOG_HTTP" != "200" ]; then
  echo "Login failed: HTTP $LOG_HTTP"
  echo "$LOG_BODY"
  exit 1
fi
if [ -z "$LOG_BODY" ]; then
  die "Login returned empty body."
fi

ACCESS_TOKEN=$(echo "$LOG_BODY" | python3 -c "import sys,json; print(json.load(sys.stdin)['accessToken'])")
AUTH_HEADER="Authorization: Bearer $ACCESS_TOKEN"

echo "Got access token (first 20 chars): ${ACCESS_TOKEN:0:20}..."

echo ""
echo "=== 1. Mint Watch ==="
SERIAL="SN-DEMO-${SUFFIX}"
NFC_HASH="a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456"
MINT_RAW=$(curl -sS -X POST "$BASE_URL/watches/mint" \
  -H "Content-Type: application/json" \
  -H "$AUTH_HEADER" \
  -d "{
    \"serialNo\": \"$SERIAL\",
    \"model\": \"Rolex Submariner\",
    \"nfcHash\": \"$NFC_HASH\"
  }" -w "\n%{http_code}")
MINT_HTTP=$(echo "$MINT_RAW" | tail -n1)
MINT_RESPONSE=$(echo "$MINT_RAW" | sed '$d')
if [ "$MINT_HTTP" != "201" ]; then
  echo "Mint failed: HTTP $MINT_HTTP"
  echo "$MINT_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$MINT_RESPONSE"
  echo "Hint: 502 usually means Fabric/CCAAS is down or chaincode not reachable. Check: docker ps | grep -E 'peer|watchauth_ccaas'"
  exit 1
fi

echo "$MINT_RESPONSE" | python3 -m json.tool
WATCH_ID=$(echo "$MINT_RESPONSE" | python3 -c "import sys,json; w=json.load(sys.stdin); print(w.get('watchId') or '')")
if [ -z "$WATCH_ID" ]; then
  echo "Mint returned empty watchId (Fabric/chaincode or gateway issue). Check: docker ps | grep watchauth_ccaas; peer logs." >&2
  exit 1
fi

echo ""
echo "Watch ID: $WATCH_ID"

echo ""
echo "=== 2. Get All Watches ==="
curl -sS -f -X GET "$BASE_URL/watches" -H "$AUTH_HEADER" | python3 -m json.tool

echo ""
echo "=== 3. Get Single Watch ==="
curl -sS -f -X GET "$BASE_URL/watches/$WATCH_ID" -H "$AUTH_HEADER" | python3 -m json.tool

echo ""
echo "=== 4. Transfer Watch (immediate) — requires newOwner + actingAs (current owner after mint is MFR-DEFAULT) ==="
DIST_USER="dist-${SUFFIX}"
curl -sS -f -X POST "$BASE_URL/watches/$WATCH_ID/transfer" \
  -H "Content-Type: application/json" \
  -H "$AUTH_HEADER" \
  -d "{\"newOwner\":\"$DIST_USER\",\"actingAs\":\"MFR-DEFAULT\"}" | python3 -m json.tool

echo ""
echo "=== 5. Verify NFC (Authentic) ==="
curl -sS -f -X POST "$BASE_URL/verify" \
  -H "Content-Type: application/json" \
  -H "$AUTH_HEADER" \
  -d "{
    \"watchId\": \"$WATCH_ID\",
    \"nonce\": \"demo-nonce\",
    \"nfcResponse\": \"$NFC_HASH\",
    \"phoneId\": \"demo-phone\"
  }" | python3 -m json.tool

echo ""
echo "=== 6. Admin dashboard metrics ==="
curl -sS -f -X GET "$BASE_URL/admin/metrics/dashboard" -H "$AUTH_HEADER" | python3 -m json.tool

echo ""
echo "Done."
