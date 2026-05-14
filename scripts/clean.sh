#!/usr/bin/env bash
set -euo pipefail

mode="${1:-out}"
case "$mode" in
  out)
    find out -mindepth 1 ! -name .gitkeep -exec rm -rf {} +
    echo "cleaned generated out/ artifacts"
    ;;
  *)
    echo "unknown clean mode: $mode" >&2
    exit 2
    ;;
esac
