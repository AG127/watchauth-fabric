#!/usr/bin/env bash

# imports  
. scripts/envVar.sh

CHANNEL_NAME="$1"
DELAY="$2"
MAX_RETRY="$3"
VERBOSE="$4"
BFT="$5"
: ${CHANNEL_NAME:="mychannel"}
: ${DELAY:="3"}
: ${MAX_RETRY:="5"}
: ${VERBOSE:="false"}
: ${BFT:=0}

: ${CONTAINER_CLI:="docker"}
if command -v ${CONTAINER_CLI}-compose > /dev/null 2>&1; then
    : ${CONTAINER_CLI_COMPOSE:="${CONTAINER_CLI}-compose"}
else
    : ${CONTAINER_CLI_COMPOSE:="${CONTAINER_CLI} compose"}
fi
infoln "Using ${CONTAINER_CLI} and ${CONTAINER_CLI_COMPOSE}"

if [ ! -d "channel-artifacts" ]; then
	mkdir channel-artifacts
fi

createChannelGenesisBlock() {
  setGlobals 1
	which configtxgen
	if [ "$?" -ne 0 ]; then
		fatalln "configtxgen tool not found."
	fi
	local bft_true=$1
	set -x

	if [ $bft_true -eq 1 ]; then
		configtxgen -profile ChannelUsingBFT -outputBlock ./channel-artifacts/${CHANNEL_NAME}.block -channelID $CHANNEL_NAME
	else
		configtxgen -profile ChannelUsingRaft -outputBlock ./channel-artifacts/${CHANNEL_NAME}.block -channelID $CHANNEL_NAME
	fi
	res=$?
	{ set +x; } 2>/dev/null
  verifyResult $res "Failed to generate channel configuration transaction..."
}

createChannel() {
	# Poll in case the raft leader is not set yet
	local rc=1
	local COUNTER=1
	local bft_true=$1
	infoln "Adding orderers"
	while [ $rc -ne 0 -a $COUNTER -lt $MAX_RETRY ] ; do
		sleep $DELAY
		set -x
    . scripts/orderer.sh ${CHANNEL_NAME}> /dev/null 2>&1
    if [ $bft_true -eq 1 ]; then
      . scripts/orderer2.sh ${CHANNEL_NAME}> /dev/null 2>&1
      . scripts/orderer3.sh ${CHANNEL_NAME}> /dev/null 2>&1
      . scripts/orderer4.sh ${CHANNEL_NAME}> /dev/null 2>&1
    fi
		res=$?
		{ set +x; } 2>/dev/null
		let rc=$res
		COUNTER=$(expr $COUNTER + 1)
	done
	cat log.txt
	# Idempotency: if the orderer already has the channel, treat as success.
	if grep -qi "channel already exists" log.txt; then
	  res=0
	fi
	verifyResult $res "Channel creation failed"
}

# joinChannel ORG
joinChannel() {
  ORG=$1
  # Windows Git Bash: peer.exe needs a Windows-native FABRIC_CFG_PATH to read core.yaml.
  case "$(uname -s 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
    mingw*|msys*)
      CFG_WIN="$(cd "${PWD}/../config" && pwd -W 2>/dev/null || true)"
      if [ -n "${CFG_WIN}" ]; then
        FABRIC_CFG_PATH="${CFG_WIN//\\//}/"
      else
        FABRIC_CFG_PATH="${PWD}/../config/"
      fi
      ;;
    *)
      FABRIC_CFG_PATH=$PWD/../config/
      ;;
  esac
  setGlobals $ORG
	local rc=1
	local COUNTER=1
	## Sometimes Join takes time, hence retry
	while [ $rc -ne 0 -a $COUNTER -lt $MAX_RETRY ] ; do
    sleep $DELAY
    set -x
    peer channel join -b $BLOCKFILE >&log.txt
    res=$?
    { set +x; } 2>/dev/null
		let rc=$res
		COUNTER=$(expr $COUNTER + 1)
	done
	cat log.txt
  # Idempotency: if the peer already joined/has the ledger, treat as success.
  if grep -qiE "ledger \\[${CHANNEL_NAME}\\] already exists|already exists" log.txt; then
    res=0
  fi
	verifyResult $res "After $MAX_RETRY attempts, peer0.org${ORG} has failed to join channel '$CHANNEL_NAME' "
}

setAnchorPeer() {
  ORG=$1
  . scripts/setAnchorPeer.sh $ORG "${CHANNEL_NAME}"
}

## Create channel genesis block
FABRIC_CFG_PATH=$PWD/../config/
BLOCKFILE="./channel-artifacts/${CHANNEL_NAME}.block"

infoln "Generating channel genesis block '${CHANNEL_NAME}.block'"
# On Windows Git Bash, Fabric's Windows binaries (configtxgen.exe) cannot read config from /c/... paths.
# Convert to a Windows-native path (C:/.../configtx).
case "$(uname -s 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
  mingw*|msys*)
    CFG_WIN="$(cd "${PWD}/configtx" && pwd -W 2>/dev/null || true)"
    if [ -n "${CFG_WIN}" ]; then
      FABRIC_CFG_PATH="${CFG_WIN//\\//}"
    else
      FABRIC_CFG_PATH="${PWD}/configtx"
    fi
    ;;
  *)
    FABRIC_CFG_PATH=${PWD}/configtx
    ;;
esac
if [ $BFT -eq 1 ]; then
  case "$(uname -s 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
    mingw*|msys*)
      CFG_WIN="$(cd "${PWD}/bft-config" && pwd -W 2>/dev/null || true)"
      if [ -n "${CFG_WIN}" ]; then
        FABRIC_CFG_PATH="${CFG_WIN//\\//}"
      else
        FABRIC_CFG_PATH="${PWD}/bft-config"
      fi
      ;;
    *)
      FABRIC_CFG_PATH=${PWD}/bft-config
      ;;
  esac
fi
createChannelGenesisBlock $BFT


## Create channel
infoln "Creating channel ${CHANNEL_NAME}"
createChannel $BFT
successln "Channel '$CHANNEL_NAME' created"

## Join all the peers to the channel
infoln "Joining org1 peer to the channel..."
joinChannel 1
infoln "Joining org2 peer to the channel..."
joinChannel 2

## Set the anchor peers for each org in the channel
infoln "Setting anchor peer for org1..."
setAnchorPeer 1
infoln "Setting anchor peer for org2..."
setAnchorPeer 2

successln "Channel '$CHANNEL_NAME' joined"
