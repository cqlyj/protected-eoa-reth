#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
require_var BASE_ADDR

cast rpc reth_activateProtectedAccount "$BASE_ADDR" --rpc-url "$RPC_URL" \
  | tee "$OUT_DIR/activation.receipt.json"

echo "Activated protected mode for $BASE_ADDR"
