#!/usr/bin/env bash
# Example: invoke WatchContract mintWatch via the optional "cli" container (./start-cli.sh).
# Requires: docker network fabric_test, peers up, watchauth committed, cli container running.

set -euo pipefail
NAME="${CLI_CONTAINER_NAME:-cli}"
ORG_MNT="/opt/gopath/src/github.com/hyperledger/fabric/peer/organizations"
ORDERER_CA="${ORG_MNT}/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"
O1_TLS="${ORG_MNT}/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"
O2_TLS="${ORG_MNT}/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"

echo "Invoking mintWatch (peers → chaincode → orderer). This can take tens of seconds; if it never returns, Ctrl+C and check:"
echo "  docker logs peer0.org1.example.com 2>&1 | tail -50"
echo "  docker logs peer0org1_watchauth_ccaas 2>&1 | tail -30"
echo ""

exec docker exec "${NAME}" peer chaincode invoke \
  -o orderer.example.com:7050 \
  --ordererTLSHostnameOverride orderer.example.com \
  --tls --cafile "${ORDERER_CA}" \
  -C mychannel \
  -n watchauth \
  --peerAddresses peer0.org1.example.com:7051 --tlsRootCertFiles "${O1_TLS}" \
  --peerAddresses peer0.org2.example.com:9051 --tlsRootCertFiles "${O2_TLS}" \
  -c '{"function":"mintWatch","Args":["SN-CLI-001","Rolex Submariner","a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456"]}'
