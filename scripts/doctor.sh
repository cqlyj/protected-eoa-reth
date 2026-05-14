#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

echo "== system =="
uname -a
echo
echo "== cpu =="
nproc
echo
memcheck
echo
echo "== disk =="
df -h . /tmp
echo
echo "== tools =="
for tool in git rustc cargo rustup cc cast node npm docker; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '%-8s ' "$tool"
    "$tool" --version | head -1 || true
  else
    printf '%-8s missing\n' "$tool"
  fi
done
echo
echo "== build deps =="
for tool in clang pkg-config; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '%-12s ok\n' "$tool"
  else
    printf '%-12s missing\n' "$tool"
  fi
done
echo
echo "JOBS=$JOBS"
