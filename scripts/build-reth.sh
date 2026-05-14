#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

profile="${1:-release}"
if [[ "$JOBS" != "1" ]]; then
  echo "Refusing JOBS=$JOBS; this repo defaults to JOBS=1 for low-memory builds." >&2
  echo "Set JOBS=1." >&2
  exit 2
fi

require_var RETH_DIR
if [[ ! -d "$RETH_DIR" ]]; then
  echo "Reth source not found; run make import-reth" >&2
  exit 2
fi

export CARGO_BUILD_JOBS=1
export MAKEFLAGS=-j1
export RUSTFLAGS="${RUSTFLAGS:--C debuginfo=0}"

memcheck
if [[ "$profile" == "debug" ]]; then
  cargo build --manifest-path "$RETH_DIR/Cargo.toml" --locked -j1 -p reth --bin reth
else
  cargo build --manifest-path "$RETH_DIR/Cargo.toml" --locked --release -j1 -p reth --bin reth
fi
memcheck
