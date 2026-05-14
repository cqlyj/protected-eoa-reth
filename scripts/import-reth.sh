#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

if [[ -d "$RETH_DIR/.git" ]]; then
  echo "Reth source already exists at $RETH_DIR"
  git -C "$RETH_DIR" status --short
  exit 0
fi

memcheck
git clone --depth 1 --branch "$RETH_REF" https://github.com/paradigmxyz/reth "$RETH_DIR"
git -C "$RETH_DIR" rev-parse --short HEAD | tee "$OUT_DIR/reth-revision.txt"
memcheck
