#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

if [[ -z "${BASE_ADDR:-}" && -n "${BASE_KEY:-}" ]]; then
  BASE_ADDR="$(cast wallet address --private-key "$BASE_KEY")"
fi

require_var BASE_ADDR
require_var TO
require_var WORLD_ID_APP_ID

case "${WORLD_ID_CREDENTIAL:-proof_of_human}" in
  orbLegacy|secureDocumentLegacy|documentLegacy|deviceLegacy|selfieCheckLegacy)
    echo "Ignoring legacy WORLD_ID_CREDENTIAL=$WORLD_ID_CREDENTIAL for make intent; using proof_of_human (World ID v4)." >&2
    WORLD_ID_CREDENTIAL=proof_of_human
    export WORLD_ID_CREDENTIAL
    ;;
esac

mode="${MODE:-one-time}"
if [[ "$mode" != "one-time" ]]; then
  echo "make intent currently supports MODE=one-time for exact MetaMask transaction intents." >&2
  exit 2
fi

hex_int() {
  local value="$1"
  if [[ "$value" == 0x* ]]; then
    value="$((16#${value#0x}))"
  fi
  if [[ "$value" == "0" ]]; then
    printf '0x0'
  else
    cast to-hex "$value"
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

token="${TOKEN:-ETH}"
nonce="${NONCE:-$(cast nonce "$BASE_ADDR" --rpc-url "$RPC_URL")}"
timestamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

if [[ "$token" == "ETH" || "$token" == "eth" || "$token" == "native" ]]; then
  value_wei="${VALUE_WEI:-$(parse_value_wei "$VALUE")}"
  tx_to="$TO"
  tx_value="$value_wei"
  tx_input="0x"
  asset="ETH"
  amount="$VALUE"
else
  amount="${AMOUNT:-${VALUE:-}}"
  if [[ -z "$amount" ]]; then
    echo "missing required variable: AMOUNT for ERC20 token base units" >&2
    exit 2
  fi
  tx_to="$token"
  tx_value="0"
  tx_input="$(cast calldata "transfer(address,uint256)" "$TO" "$amount")"
  asset="$token"
fi

intent="$OUT_DIR/intents/metamask-$mode.json"
action="${WORLD_ID_ACTION:-$WORLD_ID_ACTION_PREFIX-$mode-v1}"
signal="$BASE_ADDR:$CHAIN_ID:$nonce:$tx_to:$tx_value:$tx_input:$mode"

cat >"$intent" <<JSON
{
  "type": "protected-eoa.metamask-intent",
  "version": 1,
  "mode": "$mode",
  "created_at": "$timestamp",
  "chain_id": "$CHAIN_ID",
  "rpc_url": "$RPC_URL",
  "protected_account": "$BASE_ADDR",
  "asset": "$asset",
  "recipient": "$TO",
  "amount": "$amount",
  "transaction": {
    "nonce": "$nonce",
    "to": "$tx_to",
    "value": "$tx_value",
    "input": "$tx_input"
  },
  "world_id": {
    "environment": "$WORLD_ID_ENV",
    "app_id": "$WORLD_ID_APP_ID",
    "action": "$action",
    "signal": "$signal"
  }
}
JSON

echo "Intent written: $intent"
echo "MetaMask transaction intent:"
echo "  from:  $BASE_ADDR"
echo "  nonce: $nonce"
echo "  to:    $tx_to"
echo "  value: $tx_value"
echo "  input: $tx_input"
echo

if [[ -n "${WORLD_ID_RP_ID:-${RP_ID:-}}" && -n "${WORLD_ID_RP_SIGNING_KEY:-${RP_SIGNING_KEY:-${WORLD_ID_SIGNING_KEY:-}}}" ]]; then
  node scripts/worldid-link.mjs "$intent"
else
  echo "Set WORLD_ID_RP_ID and WORLD_ID_RP_SIGNING_KEY to generate a real IDKit link."
  exit 2
fi

echo
echo "Registering verified intent in local Reth..."
cast rpc reth_activateProtectedAccount "$BASE_ADDR" --rpc-url "$RPC_URL" >/dev/null
cast rpc reth_authorizeProtectedIntent \
  "$BASE_ADDR" \
  "$(hex_int "$nonce")" \
  "$tx_to" \
  "$(hex_int "$tx_value")" \
  "$tx_input" \
  --rpc-url "$RPC_URL" | tee "$OUT_DIR/intent.authorization.json"

echo
echo "Now send the matching transaction in MetaMask:"
if [[ "$asset" == "ETH" ]]; then
  echo "  To:    $TO"
  echo "  Value: $VALUE"
else
  echo "  Token contract: $token"
  echo "  Recipient:      $TO"
  echo "  Amount units:   $amount"
fi
echo "  Nonce must be: $nonce"
