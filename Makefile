SHELL := /usr/bin/env bash

ifneq (,$(wildcard .env))
include .env
export
endif

RPC_URL ?= http://127.0.0.1:8545
WS_URL ?= ws://127.0.0.1:8546
CHAIN_ID ?= 1337
OUT_DIR ?= out
RETH_REF ?= v2.2.0
RETH_DIR ?= reth
JOBS ?= 1
DEV_FUNDER ?= 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
DEV_FUNDER_KEY ?= 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
VALUE ?= 0.01ether
AMOUNT ?=
TOKEN ?= ETH
DATA ?= 0x
GAS ?= 21000
MAX_FEE_PER_GAS ?= 2000000000
MAX_PRIORITY_FEE_PER_GAS ?= 1000000000
VERIFIER_DATA ?= 0x
VERIFIER_SCHEME ?= worldid-v4-api
WORLD_ID_ENV ?= staging
WORLD_ID_ACTION_PREFIX ?= protected-eoa
WORLD_ID_CREDENTIAL ?= proof_of_human
WORLD_ID_POLL ?= 1

export RPC_URL WS_URL CHAIN_ID OUT_DIR RETH_REF RETH_DIR JOBS
export DEV_FUNDER DEV_FUNDER_KEY VALUE AMOUNT TOKEN DATA GAS MAX_FEE_PER_GAS MAX_PRIORITY_FEE_PER_GAS VERIFIER_DATA VERIFIER_SCHEME
export BASE_ADDR BASE_KEY TO
export WORLD_ID_ENV WORLD_ID_APP_ID WORLD_ID_RP_ID WORLD_ID_RP_SIGNING_KEY WORLD_ID_ACTION WORLD_ID_ACTION_PREFIX WORLD_ID_CREDENTIAL WORLD_ID_POLL WORLD_ID_RETURN_TO

.PHONY: help doctor setup-deps worldid-deps update-rust import-reth patch-reth build-reth build-reth-debug devnet fund balance status new-base-key
.PHONY: intent activate send-protected
.PHONY: reject-normal links clean-out

help:
	@sed -n '1,220p' README.md

doctor:
	@./scripts/doctor.sh

setup-deps:
	@./scripts/setup-deps.sh

worldid-deps:
	@npm install

update-rust:
	@./scripts/update-rust.sh

import-reth:
	@./scripts/import-reth.sh

patch-reth:
	@./scripts/patch-reth.sh

build-reth:
	@./scripts/build-reth.sh release

build-reth-debug:
	@./scripts/build-reth.sh debug

devnet:
	@./scripts/devnet.sh

fund:
	@./scripts/fund.sh

balance:
	@./scripts/balance.sh

status:
	@./scripts/status.sh

new-base-key:
	@./scripts/new-base-key.sh

intent:
	@./scripts/intent.sh

activate:
	@./scripts/activate.sh

send-protected:
	@./scripts/send-protected.sh

reject-normal:
	@./scripts/reject-normal.sh

links:
	@./scripts/links.sh

clean-out:
	@./scripts/clean.sh out
