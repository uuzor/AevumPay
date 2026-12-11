# Aevum Pay

**A stablecoin cross-border mobile payment app — for you and your agent.**

Aevum Pay is a mobile-first wallet for USD-stable money (tUSD8) on QDay Aevum. You hold a dollar-denominated
balance you can spend anywhere, receive from anyone, and set aside — and your AI agent gets its own scoped
budget inside caps **you** set on-chain, never your wallet key.

> **Testnet.** Aevum Pay runs on QDay Aevum testnet (chain `44005`). tUSD8 and tQDAY are test tokens with no
> real-world value. Contracts, payments and transfers happen on Aevum testnet.

## For you

- **Send across borders by name, not hex.** Pay any person, freelancer, merchant or agent with a human
  `@handle` (`AevumNames`, ERC-721 payment handles), a pasted address, or a saved contact. The review screen
  re-resolves the handle at confirmation — if it changed hands, the send blocks instead of paying the wrong
  wallet.
- **A dollar balance that moves at internet speed.** No correspondent banks, no waiting days for a cross-border
  transfer to clear, no card needed to pay a vendor on the other side of the world. Balances and recent
  activity read live from Aevum once your wallet connects; the app never shows demo amounts.
- **Request and get paid.** Create a shareable x402 invoice link — anyone with it pays your wallet in tUSD8
  with one signature, settled on-chain (gas sponsored by the facilitator).
- **Set money aside.** Savings is your real SessionVault balance: deposit from Main, withdraw anytime.
- **Own your name.** Handles can own an ERC-6551 token-bound account and trade on the `HandleMarketplace` —
  buying a handle buys its wallet, funds included.

## For your agent

Agents that pay for APIs, data, tools and services need spending authority — but an agent holding your wallet
key is unbounded trust. Aevum Pay gives your agent a **SessionVault** budget instead:

- Funded by you (deposit tUSD8), spent by the agent only inside hard on-chain caps: **per-payment, per-day and
  lifetime limits, an expiry, and an optional recipient allowlist**.
- **Pause or revoke instantly**, any time. Revoking never moves your remaining balance — it stays yours to
  withdraw.
- Every agent payment emits a `Drawn` event, so your Recent agent spend feed is a clean, auditable ledger of
  exactly what your agent bought, when, and for how much.

Your agent can reorder stock, settle an API bill or pay a subscription while you sleep — inside the fence you
built — and the human wallet keeps full custody throughout.

**Problem.** Cross-border payments are slow and card-bound; humans paying each other face 42-char hex
addresses (one wrong character = lost funds); and agents that pay for APIs/services need spending authority
without unbounded trust. Merchants and agent platforms need a standard way to invoice an agent and settle in
stablecoin. Aevum Pay is built for exactly that intersection: **stablecoin payments for people, with scoped
spending power for their agents**.

**User journey (mobile-first).** Open the app → connect wallet → balance and recent activity read live from
Aevum → send by `@handle`, pasted address, or saved contact → review screen shows handle + full resolved
address (the handle is re-resolved at confirmation; if it changed hands, the send blocks) → slide to confirm →
receipt with explorer link. Merchants create an x402 invoice link; payers sign one EIP-3009 authorization and
the facilitator settles. Agents operate in parallel inside their SessionVault caps, and their spends land in the
same ledger.

### Architecture

```mermaid
flowchart LR
  subgraph Consumer["Aevum Pay app (Next.js + wagmi)"]
    UI[Dashboard / Send / Request]
    HK["useHandleLookup<br/>AevumNames.resolve"]
    LW["useLiveWallet<br/>balance + Transfer logs<br/>(1,000-block chunks)"]
  end
  Wallet[User wallet<br/>signs tx / typed data]
  subgraph Chain["Aevum testnet 44005"]
    TUSD8[(tUSD8)]
    NAMES[AevumNames<br/>ERC-721 handles]
    VAULT[SessionVault<br/>agent caps]
  end
  Fac[QDay facilitator<br/>signet.qday.info]
  Gate["@qday/sdk PaymentGate<br/>(merchant server)"]
  Agent[AI agent<br/>scoped key]

  UI --> Wallet
  Wallet -->|ERC-20 transfer| TUSD8
  HK --> NAMES
  LW --> TUSD8
  Gate -->|offers / verify / settle| Fac
  Fac -->|transferWithAuthorization| TUSD8
  Agent -->|pay within caps| VAULT
  VAULT -->|Drawn| TUSD8
```

### Deployed on Aevum testnet (44005)

| Contract | Address | Explorer |
|---|---|---|
| tUSD8 (platform token) | `0x456569838f1d43009A91ebA4263147Afd7233483` | [address](https://explorer-test.qday.info/address/0x456569838f1d43009A91ebA4263147Afd7233483) |
| `AevumNames` (this project) | `0x771b95d4e5a3c64FaeA479a5A6f3Db478545B449` | [address](https://explorer-test.qday.info/address/0x771b95d4e5a3c64FaeA479a5A6f3Db478545B449) |
| `SessionVault` (this project) | `0xab550db965a24184AabE7aE52D682F68314BdcF4` | [address](https://explorer-test.qday.info/address/0xab550db965a24184AabE7aE52D682F68314BdcF4) |
| `ERC6551Registry` (this project, minimal profile) | `0x79C646976db339D46A1B1646c82AE2bb431E56a5` | [address](https://explorer-test.qday.info/address/0x79C646976db339D46A1B1646c82AE2bb431E56a5) |
| `HandleMarketplace` (this project) | `0x00DA74179B62dd3fd59991C5c2953b1A211d3308` | [address](https://explorer-test.qday.info/address/0x00DA74179B62dd3fd59991C5c2953b1A211d3308) |
| `Checkout` (kit contract, gasless EIP-3009 rail) | `0x117380F467c30E420E710725F5D1906c4A097a0D` | [address](https://explorer-test.qday.info/address/0x117380F467c30E420E710725F5D1906c4A097a0D) |

`@ada` is claimed by the deployer wallet (see the claim tx in the ledger). Full transaction history — funding,
deploys, the agent-session demo (deposit → caps → agent pays → revoke → withdraw) with explorer links and gas
costs — is in [`docs/TESTNET_TRANSACTIONS.md`](docs/TESTNET_TRANSACTIONS.md). A paced, reproducible walkthrough
is in [`docs/DEMO_SCRIPT.md`](docs/DEMO_SCRIPT.md), and [`docs/TRACKS.md`](docs/TRACKS.md) maps each
track-suggested library/protocol (Sablier, ERC-4337, ERC-8004, ERC-6551, IPFS, agent frameworks,
indexing) to what is integrated, substituted, or verifiably unavailable on Aevum.

### Environment variables (Aevum Pay additions)

Full annotated list: [`web/.env.example`](web/.env.example). The Pay-relevant subset:

| Variable | Required | Purpose |
|---|---|---|
| `NEXT_PUBLIC_NETWORKS` | yes | Networks offered, first is default, e.g. `aevum,fork` |
| `NEXT_PUBLIC_NAMES_AEVUM` / `_FORK` / `_LOCAL` | no | Your `AevumNames` registry per network (above). Unset = handles don't resolve (paste 0x addresses to pay); there is no demo-handle fallback |
| `QDAY_API_KEY` | for invoice settlement | Merchant Portal `qday_test_…` key (server-only). Names the merchant and marks `payTo` alive for the facilitator |
| `QDAY_PAY_TO` | no | Default invoice recipient when a request names none |
| `QDAY_FACILITATOR_URL` / `QDAY_MERCHANT_API_URL` | no | Service overrides (defaults: `signet.qday.info` sandbox / Portal merchant API) |
| `NEXT_PUBLIC_WC_PROJECT_ID` | no | WalletConnect (Reown Cloud, free at cloud.reown.com) project ID. Set it and the connect modal gains QR for mobile wallets (MetaMask/Rabby/WalletConnect); unset, browser-extension wallets still work via injected |

### Safety, trust and controls

- **No custody.** The app never holds keys or funds. Transfers are signed by the user's wallet; the server
  holds no user keys (the kit relayer's optional gas key is separate, test-only, and rate-limited).
- **Handle-change guard.** At confirmation the recipient handle is re-resolved on-chain; if it now points to a
  different address, the send is blocked with a plain-language warning.
- **Agent least-privilege.** A `SessionVault` agent key can only pay the vault's funds, only to allowlisted
  recipients, only within per-payment/daily/lifetime caps and expiry. Owner can pause, re-cap, or revoke
  instantly; revocation never moves the owner's remaining balance.
- **Auditability.** Every payment links to its explorer transaction; every project testnet transaction is
  listed in `docs/TESTNET_TRANSACTIONS.md`; agent spends emit `Drawn` events.
- **No demo money.** With no wallet connected (or on the wrong network) balances, savings and activity render
  empty/connect states — never seeded amounts. Main reads the wallet's live tUSD8 balance, the net-flow chart
  is bucketed from real transfer timestamps, and Savings is the real SessionVault balance with on-chain
  deposit/withdraw moves. Unclaimed handles never resolve to invented addresses.

### Known constraints (verified, not assumed)

- **QDay's `@qday-io/sdk` / CLI are not published yet.** The wiki says verbatim they *"launch in Q1 2027 and are
  not yet published on npm. Code on this page shows the planned API"*; both packages return npm `E404` today.
  The published `@qday/sdk@0.7.0` is the merchant x402 SDK used here for invoices. There is likewise no
  published testnet bundler/paymaster endpoint for direct ERC-4337 sending (`bundler.qday.io` et al. do not
  resolve), so consumer sends use EOA wallets and agent caps use our own `SessionVault` policy contract.
- **Invoice settlement** needs a Merchant Portal API key with the `payTo` registered as a business account.
  Without it, offer creation works live (verified) but the facilitator refuses settlement with
  `merchant_not_alive` (also verified). See the demo script.
- **Aevum quirks:** ~1s blocks, `eth_getLogs` capped at 1,000 blocks per call (the app scans backwards in
  chunks and stops early), HTTPS-only RPC, Shanghai EVM. Details in [Things that differ](#things-that-differ-from-ethereum).
- Invoices live in server memory (a restart forgets them); saved contacts persist in the browser only. A
  production deploy needs a shared store for invoices.

### Roadmap and business model

- **Now:** mobile cross-border send/receive/request on testnet with live-only balances and activity (no demo
  data); merchant x402 invoices; agent budget sessions; Savings wired to the SessionVault.
- **Next:** Portal-key settlement enabled per merchant; persistent invoice store; account-abstraction signer
  behind the existing `QDay` facilitator schemes when QDay publishes its AA SDK/endpoints. The pay app's
  `/agents` route already covers session management (create/pause/revoke, remaining caps, `Drawn` feed).
- **Tiered approvals (v2, designed not yet built):** spends above a per-session threshold stop being
  auto-approved and instead create an on-chain payment request the owner approves (`requestPayment` →
  owner `approveRequest` → executes), while spends inside the threshold keep settling instantly. That turns
  the current pre-authorized caps into a Ramp-style approval workflow without weakening the caps themselves.
- **Long-term product vision.** Each account holds USD-stable balances, and every human or agent gets a
  scoped wallet with rules: per-day budget, merchant/API allowlists, per-transaction cap, and approval
  thresholds that ping the human (Telegram/WhatsApp) before money moves. An agent can buy data, pay a
  freelancer, reorder inventory, or settle an API bill while the human sees a clean ledger and revokes
  access in one tap. Under the hood: x402 (+ AP2) for agent-to-service payments and card rails for merchants
  that still need them, with off-ramp to local bank accounts built in through partners. The wedge is small
  operators with too many subscriptions and vendors — freelancers, solo e-commerce sellers, small agencies,
  and cross-border contractors who earn in USD but need local currency: pay vendors and tools without handing
  each one a card, and get paid without waiting for a bank to clear. (Roadmap, not shipped: approval pings,
  AP2/card rails, and fiat off-ramp require partners and mainnet.)
- **Model:** free consumer wallet; merchants pay the facilitator's settlement economics on invoice volume;
  agent-budget sessions become a per-seat/per-workspace SaaS for teams deploying paying agents.
  Distribution: wallet-first consumer app + shareable invoice links (no merchant integration needed to start).

---

## Contents

- [Quickstart (5 minutes, no funds needed)](#quickstart-5-minutes-no-funds-needed)
- [Network details](#network-details)
- [Get test tokens](#get-test-tokens)
- [Deploy to Aevum testnet](#deploy-to-aevum-testnet)
- [Deploy the web app to Vercel](#deploy-the-web-app-to-vercel)
- [How the checkout works](#how-the-checkout-works)
- [Things that differ from Ethereum](#things-that-differ-from-ethereum)
- [Project layout](#project-layout)
- [Commands](#commands)
- [On-chain activity](#on-chain-activity)
- [FAQ](#faq)

---

## Quickstart (5 minutes, no funds needed)

You need [Node 22+](https://nodejs.org), [pnpm](https://pnpm.io/installation) and [Foundry](https://book.getfoundry.sh/getting-started/installation) (`foundryup`).

```bash
git clone --recursive https://github.com/uuzor/AevumPay.git
cd AevumPay
make install          # Solidity libs + JS packages
make check            # build, Shanghai opcode check, unit tests, fork tests
```

Run the whole app against a **local copy of Aevum**, with the real tUSD8 and free test balances:

```bash
# terminal 1: local copy of Aevum testnet on 127.0.0.1:8555 (chain 440050)
make fork

# terminal 2: deploy Checkout and give yourself test money
make deploy-fork                      # prints the Checkout address
make deal TO=<your wallet address>    # 100 tUSD8 + 10 tQDAY, on the fork only

cp web/.env.example web/.env.local
#   NEXT_PUBLIC_NETWORKS=fork,aevum
#   NEXT_PUBLIC_CHECKOUT_FORK=<address from deploy-fork>
#   RELAYER_PRIVATE_KEY=<a test key, see below>   (optional: enables gasless mode)
make dev                              # http://localhost:3000
```

Use the **Local fork / Aevum testnet** switcher in the app's header. The first time you pick the fork, your wallet offers to add "Aevum fork (local)" as a new network; after that, switching is one click and your real testnet network stays untouched.

**Why the fork has its own chain ID (440050):** it copies Aevum's state (accounts, balances, tUSD8) but anything you sign there, such as an EIP-3009 authorization or a permit, can't be replayed on the real testnet, and wallets never mix the two up. `make deploy-fork` also deploys from a random address nobody has the key to, so its contract addresses can't be claimed on the real testnet.

For a local relayer, any of anvil's [default test accounts](https://book.getfoundry.sh/anvil/#getting-started) works. Those keys are public, so the relayer refuses them on any chain but `make fork` and `make anvil`. When you add `aevum`, put a fresh test wallet's key in `RELAYER_PRIVATE_KEY` instead.

Want an empty chain instead of a fork? `make anvil` + `make deploy-local` deploys a `MockUSD8` (same decimals, EIP-712 domain and EIP-3009 functions as tUSD8) that anyone can mint with `make mint`.

---

## Network details

| | |
|---|---|
| Network | QDay Aevum Testnet |
| Chain ID | `44005` |
| RPC | `https://rpc-test.qday.info` (HTTPS only, no WebSocket) |
| Explorer | https://explorer-test.qday.info |
| Gas token | tQDAY (18 decimals) |
| Gas price | about 1 gwei. 1 tQDAY covers hundreds of contract calls. |
| EVM version | **Shanghai** |
| tUSD8 | [`0x456569838f1d43009A91ebA4263147Afd7233483`](https://explorer-test.qday.info/address/0x456569838f1d43009A91ebA4263147Afd7233483), 6 decimals, USDC-style (EIP-2612 `permit`, EIP-3009 signed transfers), EIP-712 domain `name: "tUSD8"`, `version: "2"` |
| Multicall3 | `0xcA11bde05977b3631167028862bE2a173976CA11` |

All of this is in [`packages/aevum/src/chain.ts`](packages/aevum/src/chain.ts) and [`contracts.ts`](packages/aevum/src/contracts.ts).

---

## Get test tokens

- **Discord faucet (for Builder Challenge participants):** join the [QDay Discord](https://discord.gg/bYPhjmrSfK), react ✅ in `#verify`, then run `/faucet <your address>`. You get **1 tQDAY + 5 tUSD8**, once per Discord account and once per address. No Ethereum mainnet balance needed.
- **Web faucet:** https://faucet.qday.info. Check the page for its rules.
- **Local fork:** `make deal TO=<address>` for unlimited test balances. Nothing leaves your machine.

1 tQDAY is plenty for development: deploying `Checkout` costs well under 0.01 tQDAY.

---

## Deploy to Aevum testnet

Keep your deployer key out of files and shell history. Foundry's encrypted keystore asks for the key once and a password each time:

```bash
cast wallet import aevum-deployer --interactive   # paste the key of a TEST wallet
cast wallet address --account aevum-deployer      # fund this address from the faucet

make deploy-aevum ACCOUNT=aevum-deployer          # uses real tUSD8; MERCHANT defaults to the deployer
# MERCHANT=0x... make deploy-aevum ACCOUNT=aevum-deployer   to send payments elsewhere
```

Then set `NEXT_PUBLIC_CHECKOUT_AEVUM` in `web/.env.local` and add `aevum` to `NEXT_PUBLIC_NETWORKS`.

**Putting the web app online:** see [Deploy the web app to Vercel](#deploy-the-web-app-to-vercel). The same settings apply to any other host.

> Use a wallet made only for testing. Never paste a private key into chat, an issue, or a committed file.

**Contract verification:** the explorer's verifier isn't working yet, so `forge verify-contract` will fail for now. Put your contract addresses and a link to the source (the exact commit) in your README and submission instead. The command, for when it's back:

```bash
forge verify-contract <address> src/Checkout.sol:Checkout --chain-id 44005 \
  --verifier blockscout --verifier-url https://explorer-test.qday.info/api/
```

---

## Deploy the web app to Vercel

Deploy your contract first ([above](#deploy-to-aevum-testnet)), then:

[![Deploy with Vercel](https://vercel.com/button)](https://vercel.com/new/clone?repository-url=https%3A%2F%2Fgithub.com%2Fuuzor%2FAevumPay&root-directory=web&project-name=aevum-starter-kit&repository-name=AevumPay&env=NEXT_PUBLIC_NETWORKS%2CNEXT_PUBLIC_CHECKOUT_AEVUM%2CTRUSTED_IP_HEADER&envDefaults=%7B%22NEXT_PUBLIC_NETWORKS%22%3A%22aevum%22%2C%22TRUSTED_IP_HEADER%22%3A%22x-vercel-forwarded-for%22%7D&envDescription=Your%20Checkout%20address%20from%20%60make%20deploy-aevum%60.%20Add%20RELAYER_PRIVATE_KEY%20later%20in%20Project%20Settings%20to%20turn%20on%20gasless%20checkout.&envLink=https%3A%2F%2Fgithub.com%2Fqday-io%2Faevum-starter-kit%23deploy-the-web-app-to-vercel)

The button copies this repo into your GitHub account and creates a Vercel project with **Root Directory** `web`. It asks for:

| Variable | Value |
|---|---|
| `NEXT_PUBLIC_NETWORKS` | `aevum` (prefilled). Keep it to `aevum` online: with `fork` or `local`, visitors get a "Local fork" option that points at *their own* 127.0.0.1. |
| `NEXT_PUBLIC_CHECKOUT_AEVUM` | Your Checkout address from `make deploy-aevum`. |
| `TRUSTED_IP_HEADER` | `x-vercel-forwarded-for` (prefilled). The relayer rate-limits on this header, which Vercel sets and visitors can't fake. |

Optional, in **Project Settings → Environment Variables** (then redeploy):

| Variable | Value |
|---|---|
| `RELAYER_PRIVATE_KEY` | Turns on gasless checkout. A **fresh** wallet with a little tQDAY, never one that holds anything else, and never an anvil key (the relayer refuses those on Aevum). Mark it Sensitive. |
| `NEXT_PUBLIC_DEPLOY_BLOCK_AEVUM` | Your deploy block. The Activity page starts scanning there. |
| `NEXT_PUBLIC_WC_PROJECT_ID` | Enables WalletConnect (mobile wallets). Free at [cloud.reown.com](https://cloud.reown.com). |
| `NEXT_PUBLIC_REPO_URL` | Your repo, for the Docs page's Source link. |

Doing it by hand instead: **Add New → Project**, import your repo, set **Root Directory** to `web`, add the variables above, and deploy. Keep the whole repo connected (not just `web/`): the app imports `packages/aevum` through the pnpm workspace, and Vercel reads `pnpm-lock.yaml` at the repo root.

> **The relayer's limits live in memory.** On Vercel each function instance has its own copy, so they slow down an attacker but don't stop one. Keep only a little tQDAY in the relayer, and move the limits to a shared store (for example Upstash Redis) if your app gets real traffic.

---

## How the checkout works

`Checkout` takes one token and one merchant address. Each `orderId` (any `bytes32`) can be paid once; the money goes straight to the merchant and the `Paid(orderId, payer, amount)` event is the receipt.

**Standard** (two transactions, buyer pays gas):

```
buyer ── approve(Checkout, amount) ──▶ tUSD8
buyer ── pay(orderId, amount) ───────▶ Checkout ── transferFrom ──▶ merchant
```

**Gasless** (one signature, the buyer needs no tQDAY):

```
buyer  ── signs ReceiveWithAuthorization(from, to=Checkout, value, validAfter, validBefore, nonce) ── off-chain
relayer ── payWithAuthorization(orderId, from, amount, …, v, r, s) ──▶ Checkout
           Checkout ── receiveWithAuthorization ──▶ tUSD8 ──▶ Checkout ──▶ merchant
```

Design choices you can reuse:

- The signed `nonce` must equal `Checkout.authorizationNonce(orderId)`. That binds the signature to one order, so a relayer can't reuse it to mark a different order as paid.
- `receiveWithAuthorization` (not `transferWithAuthorization`) means only the Checkout can pull the funds, so nobody can front-run the signature into a plain transfer.
- The contract doesn't know prices. Your app decides what an order costs (`priceOf` in [`web/src/lib/order.ts`](web/src/lib/order.ts)) and checks `paymentOf(orderId)` **and its amount** before delivering.

The web relayer ([`web/src/app/api/relay/route.ts`](web/src/app/api/relay/route.ts)) pays gas for anyone who calls it, so it has rails. Keep them if you build on it:

- It only calls `payWithAuthorization` on your Checkout, never anything else.
- It only relays the price your app set for that order. Otherwise anyone could burn your gas with 0.000001 tUSD8 payments.
- It skips orders that are already paid or already being submitted, and simulates before sending.
- It refuses anvil's public keys on a real network, caps the signature window at 1 hour, and rate-limits per IP and per payer with a daily cap.
- **The limits live in memory.** That works for `next start` on one server. On serverless hosts each instance has its own copy, so move them to a shared store (Redis, your database) before going live. Set `TRUSTED_IP_HEADER` to your host's client-IP header (`x-vercel-forwarded-for` on Vercel, `cf-connecting-ip` behind Cloudflare).

Known limits of this example contract, worth fixing in yours:

- **Anyone can pay any order, with any amount.** `pay(orderId, 1)` marks an order as paid for 0.000001 tUSD8, and can front-run the real buyer (whose transaction then reverts with `AlreadyPaid`). Never ship on `isPaid` alone: compare the amount (and the payer, if it matters). For production, key payments by `keccak256(payer, orderId)` or have the merchant sign each quote.
- Use unguessable order ids (the app uses random 32 bytes). Sequential invoice numbers can be claimed in advance.
- The merchant is fixed at deploy time, and tokens sent straight to the contract are stuck.

Code to read, in order:

1. [`contracts/src/Checkout.sol`](contracts/src/Checkout.sol)
2. [`contracts/test/Checkout.t.sol`](contracts/test/Checkout.t.sol): every rule above as a test
3. [`contracts/test/fork/AevumFork.t.sol`](contracts/test/fork/AevumFork.t.sol): the same flows against the real tUSD8
4. [`examples/src/pay-gasless.ts`](examples/src/pay-gasless.ts): sign + relay in about 40 lines
5. [`web/src/app/(site)/checkout/page.tsx`](web/src/app/(site)/checkout/page.tsx): both modes in the UI

---

## Things that differ from Ethereum

| | What happens | What to do |
|---|---|---|
| **Shanghai EVM** | Cancun opcodes (`MCOPY`, `TSTORE`/`TLOAD`, blob ops) don't exist. Code compiled for Cancun deploys fine, then reverts with `invalid opcode`. | Keep `evm_version = "shanghai"` in `foundry.toml` (already set). `make build` runs [`tools/check-shanghai.mjs`](tools/check-shanghai.mjs) to catch it. Don't use OpenZeppelin's `*Transient` contracts. |
| **anvil hides it** | A plain `anvil --fork-url` runs Cancun, so bad bytecode passes local tests. | Always add `--hardfork shanghai` (the Makefile does). |
| **1,000-block log limit** | `eth_getLogs` over more than 1,000 blocks fails. | Use `getLogsChunked` from `@aevum-kit/aevum`. Store your deploy block and start from there. |
| **No WebSocket RPC** | `watchContractEvent` over WS won't connect. | Poll over HTTPS (viem's default for `http()` transports). |
| **Explorer verification** | Not working yet. | See [Deploy](#deploy-to-aevum-testnet). |
| **Legacy transactions** | The kit's scripts and relayer send legacy (type 0) transactions, the same as QDay's own faucet. | `--legacy` in `forge script`, `type: "legacy"` in viem. |

---

## Project layout

```
contracts/            Foundry project
  src/Checkout.sol      the example contract
  src/AevumNames.sol    ERC-721 payment handles (@ada -> address), deployed on testnet
  src/SessionVault.sol  owner-funded agent budgets with hard caps, deployed on testnet
  src/mocks/MockUSD8.sol  local tUSD8 stand-in (anyone can mint)
  test/                 unit tests + test/fork (real tUSD8 on a fork)
  script/Deploy.s.sol   deploys Checkout to anvil, a fork or Aevum
  script/DeployPay.s.sol  deploys SessionVault + AevumNames
packages/aevum/       chain config, ABIs, EIP-3009 typed data, getLogsChunked
web/                  Next.js app (wagmi + RainbowKit)
  src/app/(pay)/          Aevum Pay mobile-first consumer UI (dashboard, send, request/invoice, agents, savings, add, settings)
  src/app/(site)/setup/   Setup check
  src/app/(site)/checkout/  standard + gasless checkout
  src/app/(site)/receipts/  receipt read from the chain
  src/app/(site)/setup/activity/  Paid events, read in 1,000-block chunks
  src/app/api/relay/      gasless relayer (server-side)
  src/app/api/invoices/   x402 invoice offers + settlement (@qday/sdk)
  src/app/pay.css         Aevum Pay design tokens and components
  src/app/globals.css     developer-site color and font; edit to rebrand
examples/             runnable TypeScript scripts
tools/check-shanghai.mjs  fails the build on Cancun-only opcodes
docs/                 demo script, testnet transaction ledger, platform analysis
LICENSE, NOTICE.md     MIT license and third-party licenses
```

---

## Commands

```
make install        Fetch Solidity libs and JS packages
make build          Compile contracts and check they are Shanghai-safe
make test           Unit tests (local, no network)
make test-fork      Tests against the real tUSD8 on a local fork of Aevum
make check          Build, tests and typecheck (CI also runs pnpm build)
make anvil          Empty local chain (31337) with Aevum's EVM rules
make fork           Local copy of Aevum testnet on 127.0.0.1:8555 (chain 440050)
make deploy-local   Deploy MockUSD8 + Checkout to `make anvil`
make deploy-fork    Deploy Checkout (real tUSD8) to `make fork`
make deploy-aevum   Deploy Checkout to Aevum testnet (ACCOUNT=<keystore>)
make deploy-pay-aevum  Deploy SessionVault + AevumNames to Aevum testnet (ACCOUNT=<keystore>)
make deploy-pay-fork   Deploy SessionVault + AevumNames to `make fork`
make mint           `make anvil` only: mint MockUSD8 (TO=, CHECKOUT=, AMOUNT=)
make deal           `make fork` only: give TO tUSD8 and tQDAY
make dev            Start the web app on http://localhost:3000
```

Examples (copy `examples/.env.example` to `examples/.env` first):

```bash
pnpm example check-setup      # chain, block, gas price and balances of ADDRESS
pnpm example pay-gasless      # BUYER_KEY signs, RELAYER_KEY submits
pnpm example read-payments    # every Paid event, 1,000 blocks at a time
```

---

## On-chain activity

Aevum Pay's contracts, payments and transfers live on Aevum testnet — check them here:

- Contract addresses on Aevum testnet (`44005`), with explorer links.
- A link to the exact commit you deployed.
- A few transaction hashes that show your app working (the receipt page and the activity page show them).
- A short demo video or a live URL.

Read the official rules on the DoraHacks challenge page. They win over anything here.

### Licenses and credit

The organizers confirmed that boilerplate, scaffolding and templates are allowed, as long as their license permits the use. This kit is MIT licensed, so you can build on it.

- Put a permissive open-source license on your repo, usually MIT or Apache 2.0.
- This project is based on the Aevum Starter Kit (MIT, PQA Labs) — see [Licenses and credit](#licenses-and-credit) below and the kit's `LICENSE` file, which is kept in this repo.
- Keep the original copyright and license headers in any file you copy from another project.
- Put a short comment above any code snippet you borrow, naming the source repo, author and license.
- List your third-party dependencies and their licenses in your README or a `NOTICE` file. [NOTICE.md](NOTICE.md) shows one way to do it.
- If you copy a whole directory or library, keep its original `LICENSE` file in that folder.

---

## FAQ

**Do I have to use `Checkout`?** No. It's an example. Keep the parts you need (`packages/aevum`, the chunked log reader, the setup checker) and replace the rest.

**Can I use account abstraction?** It isn't required for this challenge, and there's no officially supported bundler or paymaster. A normal wallet plus tUSD8 payments is enough. To spare users gas, use the gasless checkout in this kit (EIP-3009 with a relayer). For budgets, limits, expiry and revoke, write them into your own contract. You can deploy your own ERC-4337 setup if you want to, but the team won't support or debug it.

**Can I use Hardhat?** Yes. Set `evmVersion: "shanghai"` in the Solidity settings, and `hardfork: "shanghai"` for the Hardhat network.

**My transaction fails with `invalid opcode`.** You compiled for Cancun. See [Things that differ from Ethereum](#things-that-differ-from-ethereum).

**`eth_getLogs` errors on a big range.** Split it into 1,000-block chunks with `getLogsChunked`.

**Where do I ask for help?** In the [QDay Discord](https://discord.gg/bYPhjmrSfK)'s Builder Challenge channels (verify first to see them), Monday to Friday, 10:00 to 18:00 HKT.

**`pnpm audit` reports high advisories in `zod` and `decode-uri-component`.** Both come in through WalletConnect (`@reown/appkit-wallet` pins `zod` 3.22.4; `@walletconnect/utils` 2.21 uses `query-string`). They run only in the browser, are only reached when you set `NEXT_PUBLIC_WC_PROJECT_ID`, and at worst slow down the user's own tab. The relay route doesn't load them. The fix is upstream: RainbowKit moving to wagmi 3 brings WalletConnect 2.26, which drops `query-string`. Forcing newer versions with `pnpm.overrides` swaps in major versions WalletConnect wasn't tested with, so the kit doesn't.

---

Aevum Pay is MIT licensed. Based on the Aevum Starter Kit (MIT, © 2026 PQA Labs) — see [LICENSE](LICENSE).
Third-party licenses are listed in [NOTICE.md](NOTICE.md).
