# Track-Specific Libraries & Protocols — Integration Map

How each suggested technology maps to this submission on **QDay Aevum testnet (44005)**.
Principle: only claim what is deployed, tested, or verifiably unavailable — with the evidence.

## Payments & Streaming tracks

| Technology | Status here | Evidence / notes |
|---|---|---|
| **Invoice Payments** | **Integrated** | x402 invoices via the published `@qday/sdk` PaymentGate (`/api/invoices`, `/request`): live offer creation verified against `signet.qday.info` (402 challenge, `exact` scheme, `eip155:44005`). Settlement needs a Merchant Portal key + registered `payTo`; without it the facilitator refuses `merchant_not_alive` (reproduced 2026-12-09, surfaced in UI). |
| **Payroll & Vesting / streaming (Sablier, Superfluid)** | **Not deployed on 44005** | No official Sablier/Superfluid deployment exists on this chain; neither protocol's canonical contracts are present. A minimal linear-stream escrow was prototyped during the hackathon and deliberately parked (out of scope for the deadline) — `SessionVault` daily caps already model budgeted release. Revisit if either protocol deploys to Aevum. |
| **Decentralized Payments / ERC-4337** | **Alternative implemented** | QDay's own AA stack (`@qday-io/sdk`) is unpublished (npm E404; wiki: *"launch in Q1 2027… planned API"*) and no testnet bundler endpoint resolves (`bundler.qday.io` DNS-empty, verified). The facilitator does advertise `qday:erc4337` settlement kinds for 44005 (EntryPoint/policy/paymaster in `/supported`), which is the upgrade path. Today: EOA wallets (wagmi) + gasless kit relayer for Checkout + `SessionVault` session keys (scoped, capped, expiring, revocable — the AA session-key *policy* implemented directly on-chain). |
| **ERC-8004 identity registry** | **Not open for this challenge** | The upstream kit already documents this. We implement the same identity→address function with `AevumNames` (`resolve`/`reverse`), which is what the Confirmation-of-Payee flow actually consumes, plus ERC-6551 accounts bound to those identities. |

## Digital Ownership track

| Technology | Status here | Evidence / notes |
|---|---|---|
| **ERC-6551 token-bound accounts** | **Integrated (minimal profile, deployed)** | Own registry + account deployed on 44005 (`0x79C6…56a5`); `@ada`'s account `0x0b3F…817F` created, funded, and exercised through an NFT ownership round-trip (ledger #14–#23). Accounts are self-contained; the `implementation` parameter is reserved (`address(0)`), only Call operations execute — documented deviations in `contracts/src/ERC6551Account.sol`. |
| **Escrow marketplace for handles** | **Integrated (minimal)** | `HandleMarketplace` (`0x00DA…3308`): list escrows the NFT, buy pays seller + moves NFT atomically, cancel returns it. Full cycle executed on testnet with `@bob` (ledger #24–#30). No fees/bids/expiry in v1. |
| **IPFS / Arweave metadata (Pinata/thirdweb)** | **Deferred — needs an account** | No Pinata/thirdweb credentials exist in this workspace, and v1 `AevumNames` has no `tokenURI`. Roadmap: on-chain data-URI metadata first (no external dependency), IPFS pinning once a project account exists. TBAs do not depend on metadata to function. |

## Native AI Assistants track

| Technology | Status here | Evidence / notes |
|---|---|---|
| **Agent frameworks (AgentKit, Eliza, Galadriel/Near AI, LangChain)** | **Framework-agnostic agent demonstrated directly + in-app management** | The agent in the live demo is a plain scoped key executing `SessionVault.pay` inside on-chain caps — the same capability those frameworks wrap, without a framework dependency that would need its own Aevum support. Any of those frameworks can drive the identical `pay(sessionId, recipient, amount, memo)` call; caps/expiry/allowlist are enforced by the contract, not the framework. The pay app's `/agents` route is the owner-facing control plane (create/pause/revoke sessions, remaining-cap meters, `Drawn` spend feed). Tiered human approvals above a threshold are designed as v2 (see README roadmap). |
| **Encrypted key modules (KMS/enclaves)** | **Roadmap (documented)** | Testnet demo keys live in gitignored `contracts/.env` (test-only wallets, no value at risk beyond the demo float). Production path: KMS/enclave-held agent keys — the vault design needs no change, only the signer location. |

## Frontend & wallet integration

| Technology | Status here |
|---|---|
| **Viem** | Integrated everywhere: reads, writes, typed-data signing, chunked log scans. |
| **Wagmi + RainbowKit** | Integrated: `Connect` pill in the consumer shell, account/chain hooks drive live-vs-demo state, `useSignTypedData` for x402 authorizations. |
| **Encrypted private keys (AI)** | See above — testnet-only local keys; KMS is the documented production signer. |

## Indexing, querying & automation

| Technology | Status here | Evidence / notes |
|---|---|---|
| **The Graph / Envio subgraphs** | **Not available on 44005; replaced with chunked RPC indexing** | No subgraph endpoint exists for this chain. The app indexes itself: backwards 1,000-block `eth_getLogs` chunks (Aevum's per-call cap), topic-filtered by wallet, early-stop at 12 rows, ~28h scan cap at ~1s blocks — the same `getLogsChunked` helper the kit ships for `Paid` events. At testnet throughput this is seconds, not minutes. |
| **Chainlink Automation** | **Not available on 44005** | No Chainlink deployment on this chain. Scheduled logic that a cron would trigger (e.g. session expiry checks) is unnecessary here: expiry/caps are enforced lazily inside `SessionVault.pay` itself, so no keeper is required for correctness. |

## Bottom line for judges

Everything claimed above as *integrated* is deployed on 44005 and listed with explorer links in
[`TESTNET_TRANSACTIONS.md`](TESTNET_TRANSACTIONS.md). Everything else is either verifiably
unavailable on this chain today (with the check named) or explicitly roadmap — nothing is
borrowed glory from other chains.
