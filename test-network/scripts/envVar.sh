#!/usr/bin/env bash
#
# Copyright IBM Corp All Rights Reserved
#
# SPDX-License-Identifier: Apache-2.0
#

# This is a collection of bash functions used by different scripts

# imports
# test network home var targets to test-network folder
# the reason we use a var here is to accommodate scenarios
# where execution occurs from folders outside of default as $PWD, such as the test-network/addOrg3 folder.
# For setting environment variables, simple relative paths like ".." could lead to unintended references
# due to how they interact with FABRIC_CFG_PATH. It's advised to specify paths more explicitly,
# such as using "../${PWD}", to ensure that Fabric's environment variables are pointing to the correct paths.
TEST_NETWORK_HOME=${TEST_NETWORK_HOME:-${PWD}}
. ${TEST_NETWORK_HOME}/scripts/utils.sh

# Windows Git Bash: Fabric CLI tools are Windows executables (peer.exe, etc.) and they expect
# Windows-native paths (C:/...). Keep the original POSIX paths for bash logic, but derive Windows
# equivalents for any paths passed to the CLI.
case "$(uname -s 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
  mingw*|msys*)
    TEST_NETWORK_HOME_WIN="$(cd "${TEST_NETWORK_HOME}" && pwd -W 2>/dev/null || true)"
    TEST_NETWORK_HOME_WIN="${TEST_NETWORK_HOME_WIN//\\//}"
    ;;
  *)
    TEST_NETWORK_HOME_WIN=""
    ;;
esac

export CORE_PEER_TLS_ENABLED=true
export ORDERER_CA=${TEST_NETWORK_HOME}/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem
export PEER0_ORG1_CA=${TEST_NETWORK_HOME}/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem
export PEER0_ORG2_CA=${TEST_NETWORK_HOME}/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem
export PEER0_ORG3_CA=${TEST_NETWORK_HOME}/organizations/peerOrganizations/org3.example.com/tlsca/tlsca.org3.example.com-cert.pem

# Windows-native versions for CLI usage (empty on non-Windows).
export ORDERER_CA_WIN=${TEST_NETWORK_HOME_WIN:+${TEST_NETWORK_HOME_WIN}/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem}
export PEER0_ORG1_CA_WIN=${TEST_NETWORK_HOME_WIN:+${TEST_NETWORK_HOME_WIN}/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem}
export PEER0_ORG2_CA_WIN=${TEST_NETWORK_HOME_WIN:+${TEST_NETWORK_HOME_WIN}/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem}
export PEER0_ORG3_CA_WIN=${TEST_NETWORK_HOME_WIN:+${TEST_NETWORK_HOME_WIN}/organizations/peerOrganizations/org3.example.com/tlsca/tlsca.org3.example.com-cert.pem}

# For Windows CLI tools, override the default *nix paths with Windows-native paths.
# Git Bash can still read these paths, and it prevents peer.exe from mangling /c/... into config-prefixed paths.
if [ -n "${TEST_NETWORK_HOME_WIN}" ]; then
  export ORDERER_CA="$ORDERER_CA_WIN"
  export PEER0_ORG1_CA="$PEER0_ORG1_CA_WIN"
  export PEER0_ORG2_CA="$PEER0_ORG2_CA_WIN"
  export PEER0_ORG3_CA="$PEER0_ORG3_CA_WIN"
fi

# Set environment variables for the peer org
setGlobals() {
  local USING_ORG=""
  if [ -z "${OVERRIDE_ORG:-}" ]; then
    USING_ORG=$1
  else
    USING_ORG="${OVERRIDE_ORG}"
  fi
  infoln "Using organization ${USING_ORG}"
  if [ $USING_ORG -eq 1 ]; then
    export CORE_PEER_LOCALMSPID=Org1MSP
    if [ -n "${TEST_NETWORK_HOME_WIN}" ]; then
      export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG1_CA_WIN
      export CORE_PEER_MSPCONFIGPATH=${TEST_NETWORK_HOME_WIN}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
    else
      export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG1_CA
      export CORE_PEER_MSPCONFIGPATH=${TEST_NETWORK_HOME}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
    fi
    export CORE_PEER_ADDRESS=localhost:7051
  elif [ $USING_ORG -eq 2 ]; then
    export CORE_PEER_LOCALMSPID=Org2MSP
    if [ -n "${TEST_NETWORK_HOME_WIN}" ]; then
      export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG2_CA_WIN
      export CORE_PEER_MSPCONFIGPATH=${TEST_NETWORK_HOME_WIN}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
    else
      export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG2_CA
      export CORE_PEER_MSPCONFIGPATH=${TEST_NETWORK_HOME}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
    fi
    export CORE_PEER_ADDRESS=localhost:9051
  elif [ $USING_ORG -eq 3 ]; then
    export CORE_PEER_LOCALMSPID=Org3MSP
    if [ -n "${TEST_NETWORK_HOME_WIN}" ]; then
      export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG3_CA_WIN
      export CORE_PEER_MSPCONFIGPATH=${TEST_NETWORK_HOME_WIN}/organizations/peerOrganizations/org3.example.com/users/Admin@org3.example.com/msp
    else
      export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG3_CA
      export CORE_PEER_MSPCONFIGPATH=${TEST_NETWORK_HOME}/organizations/peerOrganizations/org3.example.com/users/Admin@org3.example.com/msp
    fi
    export CORE_PEER_ADDRESS=localhost:11051
  else
    errorln "ORG Unknown"
  fi

  if [ "${VERBOSE:-false}" = "true" ]; then
    env | grep CORE
  fi
}

# parsePeerConnectionParameters $@
# Helper function that sets the peer connection parameters for a chaincode
# operation
parsePeerConnectionParameters() {
  PEER_CONN_PARMS=()
  PEERS=""
  while [ "$#" -gt 0 ]; do
    setGlobals $1
    PEER="peer0.org$1"
    ## Set peer addresses
    if [ -z "$PEERS" ]
    then
	PEERS="$PEER"
    else
	PEERS="$PEERS $PEER"
    fi
    PEER_CONN_PARMS=("${PEER_CONN_PARMS[@]}" --peerAddresses $CORE_PEER_ADDRESS)
    ## Set path to TLS certificate
    CA=PEER0_ORG$1_CA
    TLSINFO=(--tlsRootCertFiles "${!CA}")
    PEER_CONN_PARMS=("${PEER_CONN_PARMS[@]}" "${TLSINFO[@]}")
    # shift by one to get to the next organization
    shift
  done
}

verifyResult() {
  local rc="${1:-1}"
  # On some shells/platforms rc may carry stray whitespace; normalize and validate.
  rc="$(echo "$rc" | tr -d '\r\n\t ' )"
  if ! [[ "$rc" =~ ^[0-9]+$ ]]; then
    fatalln "$2"
  fi
  if [ "$rc" -ne 0 ]; then
    fatalln "$2"
  fi
}
