#!/usr/bin/env bash

#
# Deploy WatchContract chaincode to mychannel
#

set -euo pipefail

ROOTDIR=$(cd "$(dirname "$0")" && pwd)
cd "${ROOTDIR}"

CHANNEL_NAME="${CHANNEL_NAME:-mychannel}"
CC_NAME="${CC_NAME:-watchauth}"
CC_SRC_LANGUAGE="${CC_SRC_LANGUAGE:-java}"
CC_SRC_PATH="${CC_SRC_PATH:-../watchauth-chaincode-java}"
CC_VERSION="${CC_VERSION:-1.0}"
CC_SEQUENCE="${CC_SEQUENCE:-auto}"
CC_INIT_FCN="${CC_INIT_FCN:-NA}"
CC_END_POLICY="${CC_END_POLICY:-OR('Org1MSP.member','Org2MSP.member')}"
CC_COLL_CONFIG="${CC_COLL_CONFIG:-NA}"

echo "Deploying chaincode:"
echo "  CHANNEL_NAME=${CHANNEL_NAME}"
echo "  CC_NAME=${CC_NAME}"
echo "  CC_SRC_LANGUAGE=${CC_SRC_LANGUAGE}"
echo "  CC_SRC_PATH=${CC_SRC_PATH}"
echo "  CC_VERSION=${CC_VERSION}"
echo "  CC_SEQUENCE=${CC_SEQUENCE}"
echo "  CC_END_POLICY=${CC_END_POLICY}"

./network.sh deployCC \
  -c "${CHANNEL_NAME}" \
  -ccn "${CC_NAME}" \
  -ccl "${CC_SRC_LANGUAGE}" \
  -ccp "${CC_SRC_PATH}" \
  -ccv "${CC_VERSION}" \
  -ccs "${CC_SEQUENCE}" \
  -cci "${CC_INIT_FCN}" \
  -ccep "${CC_END_POLICY}" \
  -cccg "${CC_COLL_CONFIG}"

