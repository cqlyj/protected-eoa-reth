#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

memcheck
rustup update stable
rustup default stable
rustc --version
cargo --version
memcheck
