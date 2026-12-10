# Aevum Pay — Demo Script

A paced, reproducible walkthrough (~5 minutes). Everything runs on **QDay Aevum testnet (44005)**;
every on-chain step links to the explorer, and the full history is in
[`TESTNET_TRANSACTIONS.md`](TESTNET_TRANSACTIONS.md).

## Before you start

- App running: `pnpm --filter web dev` → http://localhost:3000 (with `web/.env.local` pointing
  `NEXT_PUBLIC_NAMES_AEVUM` at the deployed registry — see the README env table).
- A wallet with a little tQDAY + tUSD8 on Aevum testnet (faucet: https://faucet.qday.info).
- This page open: the ledger, so tx hashes can be clicked live.

## 0:00 — The problem (30s)

> "AI agents increasingly need to pay for things — APIs, data, services. But handing an agent a wallet
> key is unlimited trust: one prompt-injection and the wallet is drained. Meanwhile humans still send
> money to 42-character hex addresses, and merchants have no standard way to invoice an agent.
> Aevum Pay fixes all three: readable handles for humans, hard-capped on-chain budgets for agents,
> and x402 invoice links for merchants — all settled in tUSD8 on Aevum."

## 0:30 — Human send by handle (90s)

1. Open the app disconnected. Point at the dashboard: balances are labelled demo data; Recent shows
   seeded demo rows. **Connect** (top-right pill) — the Main balance and Recent activity switch to the
   connected wallet's real on-chain tUSD8 (read live, chunked past Aevum's 1,000-block log limit).
2. **Send** → type `@ada`. The handle resolves **on-chain** through `AevumNames`
   (`0x771b…B449`) to `0x5030…5615`, labelled "On Aevum". (It is already claimed — see ledger tx #5.)
3. Try `@nobodyxyz` — unclaimed handles say so and suggest pasting an address instead.
4. Enter a small amount (e.g. `0.25`), optional note → **Review payment**. The review screen shows
   handle + resolved address. Note the guard: the handle is re-resolved at confirmation; if it had
   changed owners, this send would block.
5. Slide to send, sign in the wallet. The receipt shows the amount, recipient address, and an
   **explorer link** to the mined transaction. Back on Home, the payment appears in **Recent** with
   its hash linking to the explorer. Activity filters (Sent / Received) show the same chain truth.

## 2:00 — Agent budget, live on-chain (90s)

Open the ledger, rows #6–#13, and narrate the already-executed testnet demo (all hashes clickable):

> "An owner funded a `SessionVault` with 1 tUSD8 and created session #1 for an agent key: **0.5 tUSD8
> max per payment, 1 per day, 1 lifetime, expires in an hour, one allowlisted recipient.** The agent
> paid 0.25 for 'API credits' — a `Drawn` event, settled on-chain. The owner then revoked the session
> and withdrew the remaining 0.75; a post-revoke payment attempt reverts `Inactive`."

Edge cases proven the same day with free `eth_call`s (no gas): over-cap payment reverts
`OverPerPayment(600000, 500000)`; a non-agent caller reverts `NotAgent`. Reproduce the post-revoke
revert anytime:

In the app, open **Agents** (bottom nav / rail): the agent card shows remaining-today across sessions
(flips to spend-today), active session cards show today/lifetime cap bars, per-payment max, expiry, and
Pause/Resume/Revoke controls, and the *Recent agent spend* feed lists every `Drawn` with an explorer
link. Disconnected, the page shows the demo session from this walkthrough. **New agent session** (connected)
runs approve → deposit → create → optional recipient allowlist, owner-signed; the agent field accepts an
`@handle` or a raw address.

```bash
cast call 0xab550db965a24184AabE7aE52D682F68314BdcF4 \
  "pay(uint256,address,uint256,string)" 1 <recipient> 100000 "after revoke" \
  --from 0x065Ce2B32d8c304F4B8bb116079Bbf19A23f6D2b --rpc-url https://rpc-test.qday.info
# Error: execution reverted: Inactive(1)
```

## 3:00 — Handle wallet + marketplace (ERC-6551) (90s)

1. Back in `/send`, note `@ada` is more than a name: open **Add money → Handle market** (`/market`)
   and look up `ada`. The page shows its **token-bound account** (`0x0b3F…817F`) and the 0.09 tUSD8 it holds.
2. Narrate the executed round-trip (ledger rows #14–#23): the account was created deterministically,
   funded 0.1 tUSD8, then `@ada` was transferred to a second wallet — and that wallet, as the new
   NFT owner, spent 0.01 tUSD8 *from the account*. Transferring the handle back restored the deployer
   as controller. Identity, wallet, and funds move together.
3. Marketplace cycle (rows #24–#30): `@bob` was claimed, listed at 0.5 tUSD8 (escrowed in
   `HandleMarketplace`), bought by the agent wallet (`Sold`), then returned. In the UI the same
   list → approve → buy → cancel flow is live for any handle you own.
4. Safety note to say out loud: **buying a handle buys its account balance** — the market page shows
   it before you pay, and sellers should empty the account before selling. Burning a handle with a
   funded account would lock those funds (documented in the contract).

## 3:30 — Merchant invoice (x402) (60s)

1. **Add money → Request an invoice** (or `/request`). Create `0.25 tUSD8`, memo "API credits".
   The app prices it through the published `@qday/sdk` against the live QDay facilitator
   (`signet.qday.info`) and returns a payment link. (Offer creation was verified live: a 9.99 tUSD8
   invoice returned `exact` / `eip155:44005` requirements.)
2. Open the link in a second browser/profile as the payer: amount, recipient, and expiry are shown;
   **Pay** signs a one-time EIP-3009 authorization; the server verifies against the stored offer and
   settles once through the facilitator.
3. **Honest constraint:** settlement requires a Merchant Portal API key with the recipient registered
   (`QDAY_API_KEY` in the server env). Without it the facilitator refuses with `merchant_not_alive` —
   we reproduced exactly that refusal on 2026-12-09, and the UI surfaces it in plain language. With the
   key set, the same flow settles on-chain; gas is sponsored by the facilitator.
   The kit's gasless Checkout rail is also live on testnet (ledger #31–#32): buyer signs EIP-3009
   off-chain, relayer submits — try it on the `/checkout` page ("Gasless" mode when the relay is enabled).

## 4:30 — Safety recap (30s)

- No custody: the app never holds keys; every send is wallet-signed after showing handle, address, amount.
- Handle re-resolution guard blocks pays-to-changed-hands.
- Agent authority is least-privilege: caps + expiry + allowlist, owner pause/revoke, `Drawn` audit events.
- Full audit trail: [`TESTNET_TRANSACTIONS.md`](TESTNET_TRANSACTIONS.md) — every testnet transaction this
  project has ever sent, with explorer links and gas costs (total project gas so far ≈ 0.0039 tQDAY).

## Appendix — reproduce the contracts locally (no funds)

```bash
make check      # build + Shanghai check + unit tests + fork tests + typecheck
make fork       # terminal 1: local Aevum copy on 127.0.0.1:8555 (440050)
make deploy-pay-fork   # terminal 2: SessionVault + AevumNames on the fork (deterministic addresses)
```

Fork registry: `0x5FC8d32690cc91D4c39d9d3abcBD16989F875707` — claim `@ada` there and repeat step
0:30 against the fork (`NEXT_PUBLIC_NETWORKS=fork,aevum`, `NEXT_PUBLIC_NAMES_FORK=…`).
