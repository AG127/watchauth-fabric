#!/usr/bin/env bash
#
# Recreate WatchAuth CCAAS containers with the package ID currently installed on peer0.org1.
# Use after: lifecycle upgrade, new install, or when peer logs show
#   "timeout expired while starting chaincode" or
#   "peer will not accept external chaincode connection ... (except in dev mode)"
#
# Requires: peer + jq on PATH; network up; from test-network/
#
# Usage:
#   ./sync-watchauth-ccaas.sh
#   CC_LABEL=watchauth_1.0 ./sync-watchauth-ccaas.sh
#

set -euo pipefail
TN="$(cd "$(dirname "$0")" && pwd)"
cd "$TN"

export PATH="${TN}/../bin:${PATH}"
export FABRIC_CFG_PATH="${TN}/../config"

CC_LABEL="${CC_LABEL:-watchauth_1.0}"
CCAAS_PORT="${CCAAS_PORT:-9999}"
IMG="${CCAAS_IMAGE:-watchauth_ccaas_image:latest}"
CHANNEL_NAME="${CHANNEL_NAME:-mychannel}"
CC_NAME="${CC_NAME:-watchauth}"

. "${TN}/scripts/envVar.sh"

command -v peer >/dev/null 2>&1 || { echo "peer not on PATH; export PATH=\$FABRIC_SAMPLES/bin" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq required" >&2; exit 1; }

setGlobals 1
OUT=$(peer lifecycle chaincode queryinstalled -O json)
MATCH_COUNT=$(echo "$OUT" | jq --arg L "$CC_LABEL" '[.installed_chaincodes[] | select(.label == $L)] | length')
if [ "${MATCH_COUNT:-0}" -gt 1 ] 2>/dev/null; then
  echo "Warning: $MATCH_COUNT installed packages share label '$CC_LABEL' (different package hashes). Using the first; consider cleaning stale installs." >&2
  echo "$OUT" | jq -r --arg L "$CC_LABEL" '.installed_chaincodes[] | select(.label == $L) | .package_id' >&2
fi
# Prefer the installed package that is referenced by the committed chaincode on the channel.
# This avoids picking a stale install when multiple installed packages share the same label.
PACKAGE_ID=$(echo "$OUT" | jq -r \
  --arg L "$CC_LABEL" \
  --arg C "$CHANNEL_NAME" \
  --arg N "$CC_NAME" \
  '([.installed_chaincodes[]
      | select(.label == $L)
      | select(.references[$C].chaincodes? != null
          and ((.references[$C].chaincodes | map(select(.name == $N)) | length) > 0))
      | .package_id] | .[0] // empty)')

if [ -z "$PACKAGE_ID" ]; then
  # Fallback: pick first package_id for this label.
  echo "Warning: could not find a label '$CC_LABEL' package referenced by $CHANNEL_NAME/$CC_NAME; falling back to first installed by label." >&2
  PACKAGE_ID=$(echo "$OUT" | jq -r --arg L "$CC_LABEL" '[.installed_chaincodes[] | select(.label == $L) | .package_id] | .[0] // empty')
fi

if [ -z "$PACKAGE_ID" ] || [ "$PACKAGE_ID" = "null" ]; then
  echo "No installed package with label '$CC_LABEL'. Install chaincode first (e.g. ./deploy-chaincode-ccaas.sh)." >&2
  exit 1
fi

echo "Using package_id: $PACKAGE_ID"

docker rm -f peer0org1_watchauth_ccaas peer0org2_watchauth_ccaas 2>/dev/null || true

run_ccaas() {
  local name=$1
  local core_peer_address
  if [[ "$name" == peer0org1_* ]]; then
    core_peer_address="peer0.org1.example.com:7051"
  elif [[ "$name" == peer0org2_* ]]; then
    core_peer_address="peer0.org2.example.com:9051"
  else
    core_peer_address="${CORE_PEER_ADDRESS:-}"
  fi
  docker run -d --name "$name" \
    --network fabric_test \
    -e "CHAINCODE_SERVER_ADDRESS=0.0.0.0:${CCAAS_PORT}" \
    -e "CHAINCODE_ID=${PACKAGE_ID}" \
    -e "CORE_CHAINCODE_ID_NAME=${PACKAGE_ID}" \
    -e "CORE_PEER_ADDRESS=${core_peer_address}" \
    -e CORE_PEER_TLS_ENABLED=false \
    "$IMG"
}

run_ccaas peer0org1_watchauth_ccaas
run_ccaas peer0org2_watchauth_ccaas

echo "CCAAS containers restarted. Verify:"
echo "  docker ps --format '{{.Names}} {{.Status}}' | grep watchauth_ccaas"
echo "  docker logs peer0org1_watchauth_ccaas 2>&1 | tail -20"
