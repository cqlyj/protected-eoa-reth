#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

bin="$(reth_bin)"
datadir="${DATADIR:-$OUT_DIR/reth-devnet}"
log="$OUT_DIR/logs/devnet.log"
export XDG_CACHE_HOME="$ROOT_DIR/$OUT_DIR/cache"
export XDG_DATA_HOME="$ROOT_DIR/$OUT_DIR/share"
mkdir -p "$XDG_CACHE_HOME" "$XDG_DATA_HOME"

memcheck
echo "Starting Reth devnet with $bin"
echo "RPC: $RPC_URL"
echo "Log: $log"

"$bin" node \
  --dev \
  --datadir "$datadir" \
  --dev.block-time 1s \
  --http \
  --http.addr 127.0.0.1 \
  --http.port 8545 \
  --http.api eth,net,web3,txpool,debug,trace,reth \
  --ws \
  --ws.addr 127.0.0.1 \
  --ws.port 8546 \
  2>&1 | tee "$log"
