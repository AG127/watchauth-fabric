#!/usr/bin/env bash


channel_name=$1

export PATH=${ROOTDIR}/../bin:${PWD}/../bin:$PATH
ORDERER_ADMIN_TLS_SIGN_CERT="${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/server.crt"
ORDERER_ADMIN_TLS_PRIVATE_KEY="${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/server.key"

# Windows Git Bash: osnadmin.exe expects Windows-native paths (C:/...), not /c/...
case "$(uname -s 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
  mingw*|msys*)
    ORDERER_CA_WIN="$(cd "$(dirname "$ORDERER_CA")" && pwd -W 2>/dev/null)/$(basename "$ORDERER_CA")"
    ORDERER_CERT_WIN="$(cd "$(dirname "$ORDERER_ADMIN_TLS_SIGN_CERT")" && pwd -W 2>/dev/null)/$(basename "$ORDERER_ADMIN_TLS_SIGN_CERT")"
    ORDERER_KEY_WIN="$(cd "$(dirname "$ORDERER_ADMIN_TLS_PRIVATE_KEY")" && pwd -W 2>/dev/null)/$(basename "$ORDERER_ADMIN_TLS_PRIVATE_KEY")"
    ORDERER_CA_WIN="${ORDERER_CA_WIN//\\//}"
    ORDERER_CERT_WIN="${ORDERER_CERT_WIN//\\//}"
    ORDERER_KEY_WIN="${ORDERER_KEY_WIN//\\//}"
    ;;
  *)
    ORDERER_CA_WIN="$ORDERER_CA"
    ORDERER_CERT_WIN="$ORDERER_ADMIN_TLS_SIGN_CERT"
    ORDERER_KEY_WIN="$ORDERER_ADMIN_TLS_PRIVATE_KEY"
    ;;
esac

osnadmin channel join --channelID ${channel_name} --config-block ./channel-artifacts/${channel_name}.block -o localhost:7053 --ca-file "$ORDERER_CA_WIN" --client-cert "$ORDERER_CERT_WIN" --client-key "$ORDERER_KEY_WIN" >> log.txt 2>&1