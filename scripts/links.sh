#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

cat <<EOF
RPC URL: $RPC_URL
WS URL:  $WS_URL

MetaMask local network:
  Network name: Protected Reth Dev
  RPC URL:      $RPC_URL
  Chain ID:     check with: cast chain-id --rpc-url $RPC_URL
  Currency:     ETH

Standard dev account:
  Address:      $DEV_FUNDER
  Private key:  $DEV_FUNDER_KEY

Artifacts:
  $OUT_DIR/
EOF
