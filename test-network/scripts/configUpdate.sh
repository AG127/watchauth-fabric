#!/usr/bin/env bash
#
# Copyright IBM Corp. All Rights Reserved.
#
# SPDX-License-Identifier: Apache-2.0
#

# import utils
# test network home var targets to test network folder
# the reason we use a var here is considering with org3 specific folder
# when invoking this for org3 as test-network/scripts/org3-scripts
# the value is changed from default as $PWD(test-network)
# to .. as relative path to make the import works
TEST_NETWORK_HOME=${TEST_NETWORK_HOME:-${PWD}}
. ${TEST_NETWORK_HOME}/scripts/envVar.sh

# Execute python in a Windows/Git Bash friendly way.
# Usage: python_exec <args...>
python_exec() {
  local exe=""
  local -a extra=()

  if command -v python3 >/dev/null 2>&1; then
    exe="$(command -v python3)"
  elif command -v python >/dev/null 2>&1; then
    exe="$(command -v python)"
  elif command -v py >/dev/null 2>&1; then
    exe="$(command -v py)"
    extra=(-3)
  else
    # Git Bash may not surface `py`/`python` even when installed. Probe common install locations.
    local user="${USERNAME:-${USER:-}}"
    local -a candidates=(
      "/c/Users/${user}/AppData/Local/Programs/Python/Launcher/py.exe"
      "/c/Users/${user}/AppData/Local/Programs/Python/Python313/python.exe"
      "/c/Users/${user}/AppData/Local/Programs/Python/Python313/python3.exe"
      "/c/Program Files/Python313/python.exe"
      "/c/Program Files/Python313/python3.exe"
    )
    local c
    for c in "${candidates[@]}"; do
      if [ -x "$c" ]; then
        exe="$c"
        case "$c" in
          */py.exe) extra=(-3) ;;
        esac
        break
      fi
    done
  fi

  if [ -z "$exe" ]; then
    fatalln "python not found. Install Python (or ensure the launcher is installed), then re-run."
  fi

  "$exe" "${extra[@]}" "$@"
}

# Convert a path to a Windows-native form (C:/...) for Windows Fabric CLI tools.
to_win_path() {
  local p="$1"
  case "$(uname -s 2>/dev/null | tr '[:upper:]' '[:lower:]')" in
    mingw*|msys*)
      local abs dir base win
      # Make absolute path for consistent conversion.
      if [[ "$p" = /* ]]; then
        abs="$p"
      else
        abs="$(cd "$(dirname "$p")" && pwd)/$(basename "$p")"
      fi
      dir="$(cd "$(dirname "$abs")" && pwd -W 2>/dev/null || true)"
      base="$(basename "$abs")"
      win="${dir}\\${base}"
      # Convert backslashes to forward slashes (Go-on-Windows friendly)
      echo "${win//\\//}"
      ;;
    *)
      echo "$p"
      ;;
  esac
}

json_extract() {
  # json_extract <input.json> <python_expr> <output.json>
  # python_expr is evaluated with `data` bound to loaded json.
  local input="$1"
  local expr="$2"
  local output="$3"
  python_exec - "$input" "$expr" "$output" <<'PY'
import json, sys
inp, expr, outp = sys.argv[1], sys.argv[2], sys.argv[3]
with open(inp, 'r', encoding='utf-8') as f:
    data = json.load(f)
try:
    value = eval(expr, {"data": data})
except Exception as e:
    raise SystemExit(f"json_extract failed: {e}")
with open(outp, 'w', encoding='utf-8') as f:
    json.dump(value, f, indent=2, sort_keys=True)
    f.write("\n")
PY
}

json_write_envelope() {
  # json_write_envelope <channel_id> <config_update.json> <output.json>
  local channel="$1"
  local cfg_update_json="$2"
  local output="$3"
  python_exec - "$channel" "$cfg_update_json" "$output" <<'PY'
import json, sys
channel, update_path, outp = sys.argv[1], sys.argv[2], sys.argv[3]
with open(update_path, 'r', encoding='utf-8') as f:
    cfg_update = json.load(f)
env = {
  "payload": {
    "header": {"channel_header": {"channel_id": channel, "type": 2}},
    "data": {"config_update": cfg_update},
  }
}
with open(outp, 'w', encoding='utf-8') as f:
    json.dump(env, f, indent=2, sort_keys=True)
    f.write("\n")
PY
}

# fetchChannelConfig <org> <channel_id> <output_json>
# Writes the current channel config for a given channel to a JSON file
# NOTE: requires configtxlator; JSON parsing done via python on Windows-friendly setups.
fetchChannelConfig() {
  ORG=$1
  CHANNEL=$2
  OUTPUT=$3

  setGlobals $ORG

  infoln "Fetching the most recent configuration block for the channel"
  set -x
  peer channel fetch config "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_block.pb")" -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com -c $CHANNEL --tls --cafile "$ORDERER_CA"
  { set +x; } 2>/dev/null

  infoln "Decoding config block to JSON and isolating config to ${OUTPUT}"
  set -x
  configtxlator proto_decode --input "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_block.pb")" --type common.Block --output "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_block.json")"
  json_extract "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_block.json")" "data['data']['data'][0]['payload']['data']['config']" "$(to_win_path "${OUTPUT}")"
  res=$?
  { set +x; } 2>/dev/null
  verifyResult $res "Failed to parse channel configuration"
}

# createConfigUpdate <channel_id> <original_config.json> <modified_config.json> <output.pb>
# Takes an original and modified config, and produces the config update tx
# which transitions between the two
# NOTE: requires configtxlator; JSON writing done via python.
createConfigUpdate() {
  CHANNEL=$1
  ORIGINAL=$2
  MODIFIED=$3
  OUTPUT=$4

  set -x
  configtxlator proto_encode --input "$(to_win_path "${ORIGINAL}")" --type common.Config --output "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/original_config.pb")"
  configtxlator proto_encode --input "$(to_win_path "${MODIFIED}")" --type common.Config --output "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/modified_config.pb")"
  configtxlator compute_update --channel_id "${CHANNEL}" --original "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/original_config.pb")" --updated "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/modified_config.pb")" --output "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_update.pb")"
  configtxlator proto_decode --input "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_update.pb")" --type common.ConfigUpdate --output "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_update.json")"
  json_write_envelope "${CHANNEL}" "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_update.json")" "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_update_in_envelope.json")"
  configtxlator proto_encode --input "$(to_win_path "${TEST_NETWORK_HOME}/channel-artifacts/config_update_in_envelope.json")" --type common.Envelope --output "$(to_win_path "${OUTPUT}")"
  { set +x; } 2>/dev/null
}

# signConfigtxAsPeerOrg <org> <configtx.pb>
# Set the peerOrg admin of an org and sign the config update
signConfigtxAsPeerOrg() {
  ORG=$1
  CONFIGTXFILE=$2
  setGlobals $ORG
  set -x
  peer channel signconfigtx -f "${CONFIGTXFILE}"
  { set +x; } 2>/dev/null
}
