#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
require_var TO

if [[ -z "${BASE_KEY:-}" ]]; then
  echo "BASE_KEY is not set, so this script will not submit a base-key tx."
  echo "Use MetaMask manually to send from the protected account and confirm rejection."
  exit 0
fi

cast send "$TO" \
  --value "$VALUE" \
  --private-key "$BASE_KEY" \
  --rpc-url "$RPC_URL" | tee "$OUT_DIR/rejection.attempt.txt"
