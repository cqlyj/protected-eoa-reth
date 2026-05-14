#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

RPC_URL="${RPC_URL:-http://127.0.0.1:8545}"
WS_URL="${WS_URL:-ws://127.0.0.1:8546}"
CHAIN_ID="${CHAIN_ID:-1337}"
OUT_DIR="${OUT_DIR:-out}"
RETH_REF="${RETH_REF:-v2.2.0}"
RETH_DIR="${RETH_DIR:-reth}"
JOBS="${JOBS:-1}"
DEV_FUNDER="${DEV_FUNDER:-0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266}"
DEV_FUNDER_KEY="${DEV_FUNDER_KEY:-0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80}"
VALUE="${VALUE:-0.01ether}"
AMOUNT="${AMOUNT:-}"
TOKEN="${TOKEN:-ETH}"
DATA="${DATA:-0x}"
GAS="${GAS:-21000}"
MAX_FEE_PER_GAS="${MAX_FEE_PER_GAS:-2000000000}"
MAX_PRIORITY_FEE_PER_GAS="${MAX_PRIORITY_FEE_PER_GAS:-1000000000}"
VERIFIER_DATA="${VERIFIER_DATA:-0x}"
VERIFIER_SCHEME="${VERIFIER_SCHEME:-worldid-v4-api}"
WORLD_ID_ENV="${WORLD_ID_ENV:-staging}"
WORLD_ID_ACTION_PREFIX="${WORLD_ID_ACTION_PREFIX:-protected-eoa}"
WORLD_ID_CREDENTIAL="${WORLD_ID_CREDENTIAL:-proof_of_human}"
WORLD_ID_POLL="${WORLD_ID_POLL:-1}"

export ROOT_DIR RPC_URL WS_URL CHAIN_ID OUT_DIR RETH_REF RETH_DIR JOBS
export DEV_FUNDER DEV_FUNDER_KEY VALUE AMOUNT TOKEN DATA GAS MAX_FEE_PER_GAS MAX_PRIORITY_FEE_PER_GAS VERIFIER_DATA VERIFIER_SCHEME
export BASE_ADDR BASE_KEY TO
export WORLD_ID_ENV WORLD_ID_APP_ID WORLD_ID_RP_ID WORLD_ID_RP_SIGNING_KEY WORLD_ID_ACTION WORLD_ID_ACTION_PREFIX WORLD_ID_CREDENTIAL WORLD_ID_POLL WORLD_ID_RETURN_TO

mkdir -p "$OUT_DIR" "$OUT_DIR/receipts" "$OUT_DIR/intents" "$OUT_DIR/txs" "$OUT_DIR/logs"

require_var() {
  local name="$1"
  if [[ -z "${!name:-}" ]]; then
    echo "missing required variable: $name" >&2
    exit 2
  fi
}

memcheck() {
  echo "== memory =="
  free -h
}

reth_bin() {
  if [[ -x "$RETH_DIR/target/release/reth" ]]; then
    printf '%s\n' "$RETH_DIR/target/release/reth"
  elif [[ -x "$RETH_DIR/target/debug/reth" ]]; then
    printf '%s\n' "$RETH_DIR/target/debug/reth"
  elif command -v reth >/dev/null 2>&1; then
    command -v reth
  else
    echo "reth binary not found; run make import-reth && make build-reth" >&2
    exit 2
  fi
}
