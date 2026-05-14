#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
require_var BASE_ADDR

balance="$(cast balance "$BASE_ADDR" --ether --rpc-url "$RPC_URL")"
printf '{"address":"%s","eth":"%s"}\n' "$BASE_ADDR" "$balance" | tee "$OUT_DIR/balance.json"
