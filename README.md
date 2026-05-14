# protected-eoa-reth

Local patched Reth prototype for a protected EOA that still uses the same base private key in MetaMask.

The repo contains a wrapper project plus patch files for Reth `v2.2.0`. The patched client adds local protected-account state, rejects ordinary base-key transactions from protected accounts, and allows one exact MetaMask transaction after a World ID v4 verification step.

## What Exists

This is the current working behavior:

- You generate or provide a normal EOA private key.
- You import that same key into MetaMask.
- You start a local patched Reth devnet.
- You fund the EOA on the devnet.
- You activate protected mode for that EOA with `make activate`.
- Normal MetaMask transactions from that EOA are rejected.
- You define one exact transaction intent with `make intent`.
- The helper opens a World ID v4 verification link.
- After World ID verification succeeds, the helper registers the exact intent in local Reth.
- The matching MetaMask transaction is accepted.
- Other transactions from the same protected EOA are still rejected unless they match another verified intent.

For client-level testing, the patch also includes a real EIP-2718 transaction type with type byte `0x50`. That path is available through `make send-protected`, but the main demo flow uses MetaMask plus `make intent`.

## How It Works

The Reth patch adds:

- `crates/ethereum/primitives/src/protected_eoa.rs`
- a protected transaction envelope for EIP-2718 type `0x50`
- local protected-account activation state
- a local exact-intent registry keyed by account, nonce, recipient, value, and input
- txpool validation that rejects normal transactions from active protected accounts unless the transaction matches a registered intent
- Reth RPC helpers:
  - `reth_activateProtectedAccount`
  - `reth_authorizeProtectedIntent`
  - `reth_protectedAccountStatus`

World ID is used as the current verifier example only. Reth does not call World APIs during transaction validation. The CLI helper verifies the World ID v4 proof first, then registers the verified intent through the local Reth RPC method.

## Repository Layout

```text
Makefile                         CLI entrypoints
README.md                        this guide
.env.example                     local configuration template
package.json                     World ID IDKit helper dependency
patches/reth-protected-eoa.patch modified Reth files
patches/reth-protected-eoa-new-file.patch new protected_eoa.rs file
scripts/                         local devnet, funding, intent, and build helpers
out/.gitkeep                     generated output directory placeholder
reth/                            local Reth checkout, ignored by this wrapper repo
```

`reth/` is intentionally ignored in this repo. The portable source of the client changes is `patches/`.

## Setup

Copy `.env.example` to `.env` and fill the values you use locally:

```sh
BASE_ADDR=0xYourMetaMaskAddress
BASE_KEY=0xYourPrivateKey
WORLD_ID_APP_ID=...
WORLD_ID_RP_ID=...
WORLD_ID_RP_SIGNING_KEY=...
WORLD_ID_CREDENTIAL=proof_of_human
```

Install system and JS dependencies:

```sh
make doctor
make setup-deps
make worldid-deps
```

Import and patch Reth:

```sh
make import-reth
make patch-reth
```

Build the patched client:

```sh
make build-reth-debug
```

`JOBS=1` is the default. The build script refuses larger `JOBS` values and prints `free -h` before heavy build steps.

## Devnet Flow

Start the patched local Reth devnet:

```sh
make devnet
```

In another shell, fund and activate the EOA:

```sh
make fund VALUE=10ether
make activate
make status
```

At this point, the EOA is protected in the local Reth process. A normal MetaMask transfer from that account should fail unless it matches a verified intent.

Create and verify an exact ETH intent:

```sh
make intent TOKEN=ETH TO=0xRecipient VALUE=0.01ether
```

Create and verify an ERC20 transfer intent:

```sh
make intent TOKEN=0xTokenContract TO=0xRecipient AMOUNT=1000000
```

`make intent` prints:

- the account
- the nonce
- the transaction recipient
- the value
- the calldata
- the World ID action and signal
- the World ID verification link

Open the World ID link and complete verification. When verification succeeds, the helper calls `reth_authorizeProtectedIntent` and prints the exact transaction to send from MetaMask. Send that matching transaction from the protected EOA.

## Commands

```sh
make new-base-key      # generate a local EOA key/address pair
make import-reth       # clone Reth v2.2.0 into ./reth if missing
make patch-reth        # apply this repo's Reth patches
make build-reth-debug  # low-memory debug build
make devnet            # run patched Reth --dev chain
make fund              # fund BASE_ADDR from the local dev account
make activate          # activate protected mode for BASE_ADDR
make status            # show local protected status and registered intents
make intent            # World ID v4 verify and register one exact MetaMask intent
make reject-normal     # optional raw base-key rejection check with cast
make send-protected    # optional direct EIP-2718 type 0x50 test
make clean-out         # remove generated files under out/ except .gitkeep
```

## Generated Files

Runtime outputs are written under `out/`:

- `out/logs/devnet.log`
- `out/status.json`
- `out/activation.receipt.json`
- `out/intents/*.json`
- `out/intents/*.proof.json`
- `out/intents/*.verify.json`
- `out/txs/*.raw`

These are local artifacts and are ignored by Git.

## Current Boundaries

The protected state and intent registry are local in-process devnet state. Restarting `make devnet` resets activation and registered intents, so run `make activate` and `make intent` again after a restart.

The patch files were checked against Reth `v2.2.0`. Applying them to a newer Reth version may require a rebase.

World ID v4 verification happens in the CLI helper before local intent registration. Transaction validation inside Reth stays deterministic and only checks local protected state plus the exact registered intent.
