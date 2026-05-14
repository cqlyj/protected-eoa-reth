#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
require_var BASE_ADDR

memcheck
cast send "$BASE_ADDR" \
  --value "$VALUE" \
  --private-key "$DEV_FUNDER_KEY" \
  --rpc-url "$RPC_URL" | tee "$OUT_DIR/fund.txt"
