# Aevum Pay — platform capability analysis

**Date:** 9 Dec 2026 · **Chain:** QDay Aevum testnet (44005) · **Token:** tUSD8
**Question:** which QDay primitives should Aevum Pay build on — agent wallets, identity, paymaster, smart accounts, invoices — and in what order?

---

## TL;DR

| Primitive | QDay status (verified) | Verdict for Aevum Pay |
|---|---|---|
| **Agent wallets / session keys** | Announced live, but **no published addresses or endpoints**. EntryPoint is live and active. | **Build the product now, enforce with our own `SessionVault`.** Keep a provider adapter so QDay's session module can replace it later. This is the headline feature. |
| **Identity / usernames** | No QDay-native name service. ERC-8004 agent registries exist (community deployments), but that is *agent* identity, not human handles. | **Yes — but scope it to "Aevum Handles"**: claim `@name` → address, reverse lookup, resolve in send. Not a general identity system. Cut line if time is short. |
| **Stablecoin paymaster** | Docs say live, **address/endpoint unpublished**. No verified paymaster contract discoverable on the explorer; kit FAQ still says none is public. | **Don't integrate yet.** Keep the existing EIP-3009 relayer as "gas on us". Build a `GasSponsor` interface so a paymaster can drop in. |
| **Smart accounts (ERC-4337)** | Canonical **EntryPoint v0.7 is deployed** (`0x0000…da032`) and actively used; a bundler EOA is submitting `handleOps`. Factory / bundler URL / paymaster addresses are not published. | **Model it, don't ship it.** Show account type honestly ("wallet today, smart account with QDay 4337"), build the session-key UX so it survives the upgrade. |
| **Invoices** | Hosted Payment Gateway `createInvoice` is **planned Q1 2027**, but the **merchant x402 SDK is published today** (`@qday/sdk` 0.7.0) with a live sandbox on `eip155:44005` (tUSD8). | **Build now.** Use `@qday/sdk` for priced requests / payment links where a merchant key is available, and the kit's `Checkout` for on-chain order settlement. Highest ROI. |

**The wedge:** don't ship three unrelated features. Ship **agent-commerce rails**:
a merchant creates an invoice → it is addressed to `@handle` → a user's agent pays it inside its spending caps → the receipt is a `Paid` event plus a human-readable handle. Handles make it legible, sessions make it safe, invoices make it useful.

**Deadline reality:** submissions close **11 Dec 08:00 UTC**. Build the three surfaces as UI + mock state first (agents → invoices → handles), then contracts only if time remains. `SessionVault` is the one contract worth writing after that.

---

## 1. What is actually live (evidence, not docs)

Checked on 9 Dec 2026 against `rpc-test.qday.info` and the Aevum explorer:

| Fact | Evidence |
|---|---|
| EntryPoint v0.7 is deployed at the canonical address | `eth_getCode(0x0000000071727De22E5E9d8BAf0edAc6f37da032)` → 16,035 bytes; `getDepositInfo` returns a valid struct |
| Account abstraction is in real use | ~13,647 txs to the EntryPoint; `handleOps` is the top method |
| A bundler is running | EOA `0x564672599a03D22ab05EEcC83C3591DB0e86246A` has 252 `handleOps` txs, ~5.04 tQDAY, latest at block 5,275,540 |
| EntryPoint has a gas float | ~10.77 tQDAY deposited |
| Bundler / paymaster hosts are **not** live | `bundler.qday.io`, `bundler-test.qday.info`, `paymaster.qday.io`, `paymaster-test.qday.info`, `facilitator*.qday.info` → DNS `ENOTFOUND` |
| No paymaster contract is discoverable | explorer search for "Paymaster" → empty; no verified paymaster in contract search |
| ERC-8004 is in use by builders | `IdentityRegistry`, `ReputationRegistry`, `ValidationRegistry` (multiple verified deployments), plus agent-identity NFTs |
| Session-key contracts exist, but from builders | `SessionKeys` (Otto/Settle) and `SessionVault` (allowlist + per-call/daily caps + expiry) — proof of the pattern, not QDay infrastructure |
| Invoices are already being built by others | `InvoiceBook`, `InvoiceCheckout`, `InvoiceAgent`, `InvoiceEscrow`, `InvoiceMandate` — all builder contracts, not a QDay gateway |

### The two QDay SDKs (important distinction)

| Package | Status | What it is |
|---|---|---|
| `@qday-io/sdk`, `@qday-io/cli` | **404 on npm** (checked 9 Dec 2026). The wiki pages say, verbatim: *"launch in Q1 2027 and are not yet published on npm. Code on this page shows the planned API."* | The planned smart-account / payments / agent SDK (`QDAYSmartAccount`, `QDAYPayments`, `QDAYAgent`, `createSessionKey`). |
| `@qday/sdk` (+ `@qday/sdk-express`, `@qday/sdk-commerce`) | **Published, v0.7.0** (Oct–Nov 2026), maintained by `michael_pqa` | Merchant SDK for **x402** agentic payments in USD8. Ships `QDay`, `QDAY_TESTNET`, `offers()`, `verify()`, `settle()`, order metadata. |
| `@aevumpay/mcp` | Published, v0.2.3 | An MCP server that lets an assistant pay inside an on-chain allowance a user granted — the agent-wallet pattern, already packaged. |

The x402 sandbox is real: `qday_test_…` keys target **`eip155:44005` with tUSD8**, and `signet.qday.info` / `merchant-api.qday.info` resolve (root returns 404, hosts are live). Bundler/paymaster hostnames still do not resolve: `bundler.qday.io`, `paymaster.qday.io`, `bundler-test.qday.info` → DNS `ENOTFOUND`.

**Reading of this:** the 4337 rails are real and running, but the *integration surface* (factory, session module, paymaster, bundler URL) is not published. Anything we build against QDay's AA stack today would be guesswork. The wiki itself says "addresses and endpoints will be published in the docs".

The repo README is older and says "no officially supported bundler or paymaster"; the wiki says live-but-unpublished. Both agree on the practical conclusion: **don't depend on it for this build.**

---

## 2. Agent wallets and managed sessions

### What the user asked for
See all agent sessions, connect and authorise an agent, manage them.

### What QDay gives us
A session key is scoped by allowed contracts/selectors, per-call value, cumulative spend, and expiry; the smart account can revoke it. That is the right mental model, and it is exactly what a user needs to trust an agent. But the session module lives inside an unpublished smart-account deployment.

### What to build
Two layers, same UX:

1. **Session record (app layer, shippable now)**
   - Name, agent address/identity, avatar, status (`active`, `paused`, `expired`, `revoked`).
   - Caps: per-payment, per-day, total budget.
   - Allowlist: recipients/merchants, actions (`send`, `pay_invoice`), expiry.
   - Approval mode: auto within caps, or ask the human above X.
   - Activity: every draw with amount, recipient, invoice, timestamp, tx hash.

2. **Enforcement (our contract, phase B)**
   - `SessionVault.sol`, owned by the user, funded with tUSD8.
   - `setSession(agent, perPayment, daily, total, expiresAt, allowlist)`; `pay(sessionId, to, amount, memo)`; `revoke`; `pause`.
   - Checks caps, expiry and allowlist on-chain; pays the merchant directly; emits `Drawn`.
   - The agent never holds the master key or the main balance; if it is compromised it can only spend what the session allows, until revoked.
   - Modelled on the `SessionVault` already deployed on Aevum, so it is a known-good shape.
   - Alternative (no new contract): EIP-712 session grant + relayer-enforced caps. Weaker — it trusts our server. Only use as a fallback.

3. **Connect flow**
   - `/agents/connect` accepts an agent address, a QR/deep link (`aevumpay://agent?…`), or a demo agent.
   - Three steps: identity → permissions → review + hold-to-authorise.
   - The same page is the target for an **agent-initiated request**: an agent asks for a session with proposed scopes, the user edits and approves. That is the platform primitive, not just a settings screen.

4. **Demo agent**
   - A "shopping agent" button that makes a real-looking purchase inside the caps, so a judge can see the policy work without wiring an LLM.
   - Receipts and activity show "Paid by Ada's agent · within session".

### Why not wait for QDay
The UI and data model are identical whether enforcement is our vault or a 4337 session module. Build `SessionProvider` with two adapters: `localVault` (now) and `qday4337` (when addresses land). The upgrade is then invisible to the user.

### UI honesty
Label the mode: "Enforced on-chain" vs "Demo session (policy simulated)" — never both at once. Show the exact caps and expiry on the authorize screen, not buried in a detail page.

---

## 3. Identity: should we do it?

**Yes, but as handles, not identity.**

### The case for
- A payment app's worst UX is a 42-character address. `@ada` fixes sending, requesting, invoices, receipts and QR codes in one move.
- It makes agents legible too: "paid by @shop-agent" is auditable and human.
- It is a real on-chain primitive we can own, and it composes with invoices (invoice addressed to a handle) and sessions (allowlist by handle).
- QDay has no native human name service, so this is genuine differentiation.

### The case against
- On-chain `handle → address` is public. Linking a person's handle to their balance is a privacy regression if forced. Make it **opt-in**, and keep an address-only mode.
- Squatting and transfers need rules (reserved names, normalisation, release).
- ERC-8004 is not the answer here: it is an ERC-721 agent registry (`agentURI`, metadata, reputation, validation), with no reverse human resolution. It is useful later for agent discovery/reputation; it is not a username system.
- ENS is not deployed on Aevum; bridging it adds moving parts for no demo value.

### Proposed scope: `AevumNames`
- Normalise `[a-z0-9-]{3,20}`, reserve a blocklist (`admin`, `support`, `aevum`, `pay`, …).
- `claim(name)` (ERC-721 or plain registry), `release`, `transfer`, `resolve(name) → address`, `reverse(address) → name`.
- Off-chain profile (display name, avatar) keyed by handle; the chain only owns ownership.
- Send input accepts `@handle`, address, or QR; resolution shows the address and a "first seen" hint so the user can verify.
- If a saved contact's handle resolves to a new address, warn loudly and require confirmation.
- Reverse records are opt-in; receipts can show either handle or truncated address.
- Phase B contract; Phase A is a mock registry + claim screen + send resolution.

### Where it appears
Onboarding (optional "claim your handle"), Settings → Profile, Send recipient field, Review (handle + address), Done/receipt, public profile page (`/u/[handle]` with Send/Request), invoice merchant line.

---

## 4. Stablecoin paymaster

### Findings
- QDay says a stablecoin paymaster is live on Aevum and lets users/agents pay gas in USD8.
- No address, no endpoint, no verified contract is published or discoverable.
- The kit's own FAQ says there is no public paymaster that takes tUSD8 yet, and recommends the EIP-3009 relayer for gasless payments.
- The EntryPoint holds a gas float, and a bundler is active, so the AA stack itself is real.

### Decision
Do **not** gate the product on it. Today's "gasless" is our relayer paying tQDAY for an EIP-3009 authorization — that is honest and already works.

Design for the swap:
- `GasSponsor` interface: `sponsor(kind: "authorization" | "userop", payload) → { mode, sponsor, cost }`.
- UI shows a single **Gas** row: `Sponsored by Aevum (testnet)` or `You pay ~0.0001 tQDAY`, never "pay gas in tUSD8" until a paymaster actually accepts tUSD8.
- When QDay publishes the paymaster, add a `QdayPaymasterAdapter`; the UI does not change.

If we want a real paymaster demo later: deploy a `VerifyingPaymaster` and run Alto. That is infrastructure work, not UI work, and not worth the remaining time.

---

## 5. Smart accounts (ERC-4337)

### Findings
- EntryPoint v0.7 canonical address is deployed and busy; `handleOps` is landing.
- No published `SimpleAccountFactory`/account implementation, no bundler URL, no paymaster.
- So we can *verify* AA is live, but we cannot *create* a smart account or submit a UserOperation without inventing our own factory + running a bundler.

### Decision
- Keep the EOA + relayer as the shipping path.
- In Settings, show **Account type: Wallet (EOA)** with an honest row: "Smart account — arrives with QDay 4337 endpoints". Do not fake an upgrade.
- Build the session-key UX (section 2) so that when accounts land, sessions become on-chain scoped keys rather than a vault.
- If we deploy our own `SessionVault`, it works for EOA users today and remains useful as a policy layer for smart accounts tomorrow.

### What would change our mind
QDay publishing: account factory address, account implementation, bundler URL, paymaster address, session module ABI. With those, a 4337 upgrade flow becomes a 1–2 day job, not a rewrite.

---

## 6. Invoices

### Findings
- The hosted Payment Gateway `createInvoice` is planned for Q1 2027 — not live.
- The installable `@qday/sdk` is an **x402 merchant SDK**, not an invoice API: it prices HTTP routes (`requirePayment`), returns a 402 with offers, then `verify()` / `settle()` through the QDay facilitator. It records `order_id`, `product_ref`, `agent_id` as metadata. Good for "pay to unlock this link/API"; it does not give a consumer an invoice list, a shareable invoice page, or a due date.
- The kit's `Checkout` already does the hard part: unique `orderId`, one payment per id, `Paid(orderId, payer, amount)`, `isPaid`, and gasless `payWithAuthorization`.
- The README explicitly frames the order id as an invoice id. "QDay already has an invoice" is true at the contract level, not at the API level.
- The current relayer prices payments from a static `priceOf(orderId)` demo order, so real invoices require server-side invoice lookup before gasless payment.

### What to build
A first-class **Invoice / Request** object, using `Checkout` for settlement:

```
Invoice {
  id: bytes32           // orderId
  merchant: address
  payer?: address | handle
  amount: bigint
  memo: string
  createdAt, expiresAt
  status: "open" | "paid" | "expired" | "cancelled"
  paidBy?, paidAt?, txHash?
  agentSessionId?
}
```

- Create: amount, memo, expiry, optional payer handle, "agent may pay this" toggle. One sheet from home, plus a full `/invoices/new` for merchant mode.
- Share: link `/i/[id]`, QR, copy, native share. The link is the invoice.
- Payer view: merchant handle/avatar, memo, amount, expiry, "Pay" → existing send flow with the amount locked. Gasless via EIP-3009.
- Merchant view: list with open/paid/expired, totals, detail with share and status.
- Receipts reuse `/send/done`; the `Paid` event is the proof.
- Agent-payable invoices: an agent session can settle an open invoice if the merchant is allowlisted and caps pass; activity says "Paid by @agent".

### API shape (mirror QDay, so the swap is trivial)
```
POST /api/invoices { amount, currency, memo, expiresIn, payer? }
  → { id, paymentUrl, expiresAt }
GET  /api/invoices/:id
POST /api/invoices/:id/pay   // payer-signed EIP-3009, relayed
```
Server-side must enforce: known id, exact amount, not expired, not paid, one-time (the contract enforces the last two).

### Phase B contract (only if time)
`InvoiceBook.sol`: merchant registers `orderId → { amount, dueBy, memoHash, payer }`; `Checkout` still moves the money. This closes the current gap where the contract does not know the price. For the demo, the app/relayer lookup is enough.

---

## 7. How the pieces combine

The demo narrative, one flow:

1. Ada claims `@ada` (handle).
2. Ada connects "Shopping agent", authorises 20 tUSD8/day, 5 per payment, allowlist `@coffee`, expires in 7 days.
3. `@coffee` creates an invoice for 4.50 tUSD8, addressed to `@ada`, memo "beans".
4. The agent pays the invoice inside its caps. No wallet popup.
5. Ada gets a receipt: `@coffee → @ada · 4.50 tUSD8 · paid by agent · 3.50 left today`, with the `Paid` tx link.
6. Ada opens `/agents`, sees the draw, drops the daily cap to 2, or revokes.

That is a payment app that is *of* this chain, not a generic wallet with a new coat of paint.

---

## 8. Build order (48 hours to submission)

### Phase A — UI + mock state (ship this)
| # | Slice | Routes | Notes |
|---|---|---|---|
| 1 | **Agent sessions** | `/agents`, `/agents/connect`, `/agents/[id]` | Hub with budget summary, list, connect/authorise steps, detail with caps + activity + pause/revoke, demo agent. Seed 2 sessions. |
| 2 | **Invoices** | `/invoices`, `/invoices/new`, `/invoices/[id]`, `/i/[id]` | Merchant list + create sheet + public payer page; home "Request" entry; share links. Use seeded + locally created invoices. |
| 3 | **Handles** | `/u/[handle]`, claim in onboarding/settings | Claim screen, mock registry, resolve `@` in send, show on review/receipt/activity. |
| 4 | **Wiring + polish** | — | Receipt/activity badges ("agent", "invoice"), demo seed data, empty states, 390 px + 1440 px pass, screenshots, README section. |

Add to the existing `PayProvider`:
`agentSessions`, `invoices`, `handles` + actions `connectAgent`, `updateSession`, `revokeSession`, `createInvoice`, `markInvoicePaid`, `claimHandle`, `resolveHandle`. Keep the mock in `lib/pay/` beside the current store.

### Phase B — contracts (only if Phase A is done)
1. `SessionVault.sol` + tests + deploy to Aevum. Wire `/agents` to it.
2. `AevumNames.sol` + deploy. Wire claim/resolve.
3. `InvoiceBook.sol` if the relayer needs on-chain amounts. Otherwise extend `priceOf` to a server-side invoice store.

### Phase C — QDay platform (after addresses are published)
- 4337 smart account upgrade (factory + bundler + paymaster).
- Session keys as the vault's replacement.
- Hosted `createInvoice` / subscriptions / streams / webhooks.
- x402 pay-per-request for agent API calls.

---

## 9. Risks and guardrails

- **Privacy:** handle ↔ address is public. Opt-in only, and do not publish address books.
- **Custody:** an agent vault holds user funds. Caps, expiry, allowlist, pause, revoke, and a clear "agent can spend up to X" screen are mandatory. Never give an agent the main balance.
- **Price enforcement:** today `Checkout` does not know the price; the relayer does. Any real invoice payment must look up the invoice server-side and reject expired/overpaid/unknown ids.
- **Docs vs reality:** QDay's AA pages describe a system ahead of its published addresses. Never hardcode an address from a doc example; verify `eth_getCode` first.
- **Deadline:** contracts and 4337 are not demo-critical. A coherent mocked flow with honest labels beats a half-wired integration.
- **Language:** "testnet", "sponsored gas", "demo session" where true. No promises of yield, mainnet, or tUSD8 gas until they exist.

---

## 10. What we need from QDay

To move from Phase A to Phase C, ask for:
1. Aevum EntryPoint, account factory, account implementation, session-key module addresses.
2. Alto bundler URL for Aevum testnet.
3. Stablecoin paymaster address + `paymasterAndData` format, and whether it accepts tUSD8.
4. Payment Gateway base URL + `createInvoice` spec (even a draft).
5. x402 facilitator endpoint and supported scheme for `eip155:44005`.

Until then: build the product, own the policy layer, and keep every integration behind an adapter.
