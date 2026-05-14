#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
require_var BASE_ADDR
require_var TO
require_var BASE_KEY

tx_type="50"

hex_int() {
  local value="$1"
  if [[ "$value" == 0x* ]]; then
    value="$((16#${value#0x}))"
  fi
  if [[ "$value" == "0" ]]; then
    printf '0x'
  else
    local hex
    hex="$(cast to-hex "$value")"
    hex="${hex#0x}"
    if (( ${#hex} % 2 == 1 )); then
      hex="0$hex"
    fi
    printf '0x%s' "$hex"
  fi
}

trim_hex_int() {
  local value="${1#0x}"
  while [[ "$value" == 0* ]]; do
    value="${value#0}"
  done
  if [[ -z "$value" ]]; then
    printf '0x'
  else
    if (( ${#value} % 2 == 1 )); then
      value="0$value"
    fi
    printf '0x%s' "$value"
  fi
}

normalize_hex() {
  local value="${1:-0x}"
  if [[ "$value" == 0x* ]]; then
    printf '%s' "$value"
  else
    printf '0x%s' "$value"
  fi
}

parse_value_wei() {
  local value="$1"
  if [[ "$value" =~ ^([0-9]+([.][0-9]+)?)(ether|gwei|wei)$ ]]; then
    cast to-wei "${BASH_REMATCH[1]}" "${BASH_REMATCH[3]}"
  else
    cast to-wei "$value" "${VALUE_UNIT:-wei}"
  fi
}

base_from_key="$(cast wallet address --private-key "$BASE_KEY")"
if [[ "${base_from_key,,}" != "${BASE_ADDR,,}" ]]; then
  echo "BASE_KEY derives $base_from_key, not BASE_ADDR=$BASE_ADDR" >&2
  exit 2
fi

nonce="${NONCE:-$(cast nonce "$BASE_ADDR" --rpc-url "$RPC_URL")}"
value_wei="${VALUE_WEI:-$(parse_value_wei "$VALUE")}"
input="$(normalize_hex "$DATA")"
verifier_data="$(normalize_hex "$VERIFIER_DATA")"

unsigned_rlp="$(cast to-rlp "[\"$(hex_int "$CHAIN_ID")\",\"$(hex_int "$nonce")\",\"$(hex_int "$MAX_PRIORITY_FEE_PER_GAS")\",\"$(hex_int "$MAX_FEE_PER_GAS")\",\"$(hex_int "$GAS")\",\"$BASE_ADDR\",\"$TO\",\"$(hex_int "$value_wei")\",\"$input\",[],\"$verifier_data\"]")"
signing_hash="$(cast keccak "0x$tx_type${unsigned_rlp#0x}")"
signature="$(cast wallet sign --no-hash --private-key "$BASE_KEY" "$signing_hash")"
sig="${signature#0x}"
r="$(trim_hex_int "0x${sig:0:64}")"
s="$(trim_hex_int "0x${sig:64:64}")"
v_hex="${sig:128:2}"
v_dec=$((16#$v_hex))
if (( v_dec >= 27 )); then
  v_dec=$((v_dec - 27))
fi
v="$(hex_int "$v_dec")"

signed_rlp="$(cast to-rlp "[\"$(hex_int "$CHAIN_ID")\",\"$(hex_int "$nonce")\",\"$(hex_int "$MAX_PRIORITY_FEE_PER_GAS")\",\"$(hex_int "$MAX_FEE_PER_GAS")\",\"$(hex_int "$GAS")\",\"$BASE_ADDR\",\"$TO\",\"$(hex_int "$value_wei")\",\"$input\",[],\"$verifier_data\",\"$v\",\"$r\",\"$s\"]")"
raw_tx="0x$tx_type${signed_rlp#0x}"
raw_path="$OUT_DIR/txs/protected.raw"

printf '%s\n' "$raw_tx" >"$raw_path"
echo "Protected EIP-2718 raw tx written: $raw_path"
echo "protected account: $BASE_ADDR"
echo "to: $TO"
echo "value wei: $value_wei"
echo "nonce: $nonce"
echo "signing hash: $signing_hash"

if [[ "${DRY_RUN:-0}" == "1" ]]; then
  echo "DRY_RUN=1, not publishing"
  exit 0
fi

cast publish "$raw_tx" --rpc-url "$RPC_URL" | tee "$OUT_DIR/protected.receipt.txt"
