#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

memcheck
sudo apt-get update
sudo apt-get install -y git curl ca-certificates build-essential pkg-config libclang-dev
memcheck
