#!/usr/bin/env bash
#
# Optional Fabric CLI container (fabric-tools). The default test-network compose file
# does NOT define a "cli" service — lifecycle/peer commands normally run on the HOST
# via fabric-samples/bin/peer when you use ./network.sh and scripts from test-network/.
#
# Use this when you want: docker exec cli peer ...
#
# Usage:
#   ./start-cli.sh           # detached cli (docker exec cli peer ...)
#   ./start-cli.sh -it       # interactive bash, then remove container on exit
#

set -euo pipefail
TN="$(cd "$(dirname "$0")" && pwd)"
cd "$TN"

IMG="${FABRIC_TOOLS_IMAGE:-hyperledger/fabric-tools:latest}"
NAME="${CLI_CONTAINER_NAME:-cli}"

run_interactive=false
case "${1:-}" in
  -it|--interactive) run_interactive=true ;;
esac

docker rm -f "$NAME" 2>/dev/null || true

# Paths inside container match older fabric-samples tutorials (organizations tree only).
ORG_MNT="/opt/gopath/src/github.com/hyperledger/fabric/peer/organizations"

# Working directory (peer looks for TLS material via absolute paths below).
# Do NOT set FABRIC_CFG_PATH to this tree — fabric-tools needs core.yaml from the image (/etc/hyperledger/fabric).
PEER_HOME="${ORG_MNT}/.."

docker_args=(
  --name "$NAME"
  --network fabric_test
  -v "${TN}/organizations:${ORG_MNT}"
  -w "${PEER_HOME}"
  -e CORE_PEER_TLS_ENABLED=true
  -e CORE_PEER_LOCALMSPID=Org1MSP
  -e CORE_PEER_MSPCONFIGPATH="${ORG_MNT}/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
  -e CORE_PEER_ADDRESS=peer0.org1.example.com:7051
  -e CORE_PEER_TLS_ROOTCERT_FILE="${ORG_MNT}/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"
  -e ORDERER_CA="${ORG_MNT}/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"
)

if [ "$run_interactive" = true ]; then
  exec docker run --rm -it "${docker_args[@]}" "$IMG" bash
fi

docker run -d "${docker_args[@]}" "$IMG" tail -f /dev/null
echo "Started ${NAME} on network fabric_test."
echo "Examples:"
echo "  docker exec ${NAME} peer lifecycle chaincode querycommitted -C mychannel -n watchauth"
echo "  ${TN}/cli-invoke-mint-watch.sh   # same paths as below, no terminal wrap issues"
echo "Interactive:"
echo "  docker exec -it ${NAME} bash"
