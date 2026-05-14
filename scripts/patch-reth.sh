#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

require_var RETH_DIR
if [[ ! -d "$RETH_DIR/.git" ]]; then
  echo "Reth source not found; run make import-reth" >&2
  exit 2
fi

tracked_patch="$ROOT_DIR/patches/reth-protected-eoa.patch"
new_file_patch="$ROOT_DIR/patches/reth-protected-eoa-new-file.patch"

can_apply() {
  git -C "$RETH_DIR" apply --check "$tracked_patch" >/dev/null 2>&1 &&
    git -C "$RETH_DIR" apply --check "$new_file_patch" >/dev/null 2>&1
}

already_applied() {
  git -C "$RETH_DIR" apply --reverse --check "$tracked_patch" >/dev/null 2>&1 &&
    git -C "$RETH_DIR" apply --reverse --check "$new_file_patch" >/dev/null 2>&1
}

if can_apply; then
  git -C "$RETH_DIR" apply "$tracked_patch"
  git -C "$RETH_DIR" apply "$new_file_patch"
  echo "Applied protected EOA patches to $RETH_DIR"
  exit 0
fi

if already_applied; then
  echo "Protected EOA patches are already applied in $RETH_DIR"
  exit 0
fi

echo "Protected EOA patches do not apply cleanly to $RETH_DIR" >&2
echo "Expected base: Reth $RETH_REF" >&2
git -C "$RETH_DIR" status --short >&2
exit 1
