#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
require_var BASE_ADDR

cast rpc reth_protectedAccountStatus "$BASE_ADDR" --rpc-url "$RPC_URL" | tee "$OUT_DIR/status.json"
