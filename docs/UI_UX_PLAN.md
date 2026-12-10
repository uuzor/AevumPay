# Aevum Pay — UI/UX Plan

**Scope:** UI and UX only. No contract or protocol changes in this phase.
**Source designs:** `balance.html`, `send.html`, `transfer.html`, `charts.html` (repo root).
**Target app:** `web/` — a consumer tUSD8 payment app on QDay Aevum testnet (chain `44005`).
**Working name:** **Aevum Pay** (rename freely; the plan is name-agnostic).

---

## 0. The short version

We are not building a dashboard for developers. We are building a **money app** where tUSD8 is the money, Aevum is the rail, and every screen answers one of four questions:

1. How much do I have?
2. Where did it go?
3. Can I move it safely?
4. What can this app or agent do with it?

The HTML gives us the visual language for the answer: **one huge balance, two clear actions, a cinematic swipe to send, a receipt that feels earned, and a quiet slide for moving money to savings.** We keep that. We unify the three different palettes into one system, design the screens the HTML does not cover (splash, onboarding, auth, deposit, activity, settings, errors), and reserve a second phase for the platform-integration surfaces (smart accounts, scoped sessions, budgets, identity, merchants, agents).

**Recommended defaults**

| Decision | Recommendation |
|---|---|
| Theme | Dark-first, light theme supported by tokens |
| Brand | Aevum Pay |
| Accent | Electric blue `#0A7CFF`; aurora reserved for "money in motion" |
| Dashboard actions | `Send` (primary) + `Move` (secondary); `Add money` lives as a `+` in the balance header |
| Savings | A real vault balance in the UI; mocked until a vault contract exists |
| Deposit | Receive + testnet faucet first; on-ramp designed but marked "mainnet" |
| Auth | Wallet connect now; passkey/smart-account flow designed for Phase 2 |
| Nav | 4 bottom tabs: Home, Activity, Savings, Settings |
| Dev pages | Move `Setup`, `Checkout`, `Docs` behind a "Developer" section |

---

## 1. What the repo gives us

### 1.1 Current web app

| Area | What exists | Reuse |
|---|---|---|
| Stack | Next.js `16.4.3`, React 19, wagmi, viem, RainbowKit, plain CSS (no Tailwind) | Keep |
| Root layout | Global `Header` + `Providers` in `web/src/app/layout.tsx` | Restructure into app shell + secondary shell |
| `/` | Developer setup checker (wallet, network, gas, tUSD8, contract) | Move to `/setup`, restyle as "Developer" |
| `/checkout` | Demo checkout with gasless (EIP-3009) and standard modes | Logic is gold; UI is a form and must be replaced |
| `/activity` | Chunked `Paid` event reader with table and filters | Data layer reusable; UI becomes the activity list |
| `/receipts/[orderId]` | On-chain receipt verification | Reuse for the receipt screen; redesign |
| `/docs` | Full developer documentation | Keep, restyle later |
| Hooks | `useToken`, `useNetwork`, `short`, `orderLabel`, `explain` | Reuse |
| Backend | `/api/relay` gasless relayer with rate limits | Reuse; hide "gasless vs standard" from consumers |

**Gaps for a payment app:** no splash, no onboarding, no auth flow, no dashboard, no recipient picker, no amount entry, no savings, no deposit, no profile/settings, no consumer activity UI, no error states, no light theme, no mobile navigation.

### 1.2 The four HTML designs

| File | What it actually shows | Interaction | Verdict |
|---|---|---|---|
| `balance.html` | A dark money card: account label, giant animated amount, a white currency pill with a drop-down, a daily delta chip, a 2-up action pair, and four internal views: loading → amount entry → processing → done | Odometer roll, view height + rise animation, quick-amount chips, shine-on-pending | **The dashboard.** Only a loading snapshot is captured, but the CSS reveals all states |
| `send.html` | An immersive full-screen payment confirmation: aurora/tray, recipient avatar, amount, note, `From / Fee / Arrives` rows, a "Swipe to send" capsule that lifts into a light trail, then a receipt with a ring and drawn check | Drag-to-send with armed/release states, sending animation, receipt reveal | **The signature send moment.** Keep almost all of it, restyle to our tokens |
| `transfer.html` | A light/dark widget with `From Savings → To Alex Johnson`, an FX pill, an editable amount, and a "Slide to transfer" track that morphs into success | Slider drag, thumb arrow→check, card cross-fade, floating dark-mode switch | **The move-to-savings pattern.** Replace FX with account movement and drop the theme switch |
| `charts.html` | A white analytics card: asset header, animated price, range tabs (1H–1Y), candle/line toggle, chart, high/low/volume, Buy/Sell | Range + chart-type switching, live price ticker, toast | **Borrow the sparkline + range tabs only.** Candles and Buy/Sell are trading UI, not payments |

> Note: these files are Cue live-preview snapshots. The visible markup is a static state, and the React module is loaded remotely. `balance.html` captured the "Checking your balance…" state, so the rest of that component is reconstructed from its CSS classes (`.bc-entry`, `.bc-quick`, `.bc-proc`, `.bc-done`, etc.). Treat the HTML as the design source, not as a spec.

### 1.3 What to keep and what to change

**Keep**

- One enormous, tabular-numeral balance as the hero.
- Animated view transitions inside one card (`rise`, height morph).
- The white capsule pill as the single "selector" control.
- A 2-up action pair with 56–64px pill buttons.
- Swipe-to-confirm as the commit gesture, with a real press/spring feel.
- The aurora "tray → light trail → receipt" sequence on send.
- Share/amount odometer, quick-amount chips, shine-on-pending.
- Inter / Inter Tight / JetBrains Mono, generous 28–32px radii, black-on-charcoal.

**Change**

- Three palettes (`#212121`, `#05061A`, `#F5F5F7`) → one token set with dark/light.
- Currency/FX pill → **account selector** (`Main ⇄ Savings`). tUSD8 is the only asset.
- "Buy/Sell" chart card → net-flow sparkline, savings growth, or activity volume.
- Floating theme switch on the transfer widget → theme lives in Settings.
- Gradient text everywhere → only the pending "shining" label.
- Pinterest avatar → generated/local avatars; no external hotlinks in production.
- Swipe-only confirmation → swipe **plus** a keyboard/assistive "Hold to send" fallback.
- No network, fee, or testnet context → always visible, but quiet.
- No desktop layout → a real 2-column desktop shell.

---

## 2. Product framing

**Who it is for**

- A person who wants to send dollars to a friend, save a little, and see exactly what happened.
- A merchant who wants to accept a payment without a checkout form full of jargon.
- Later: an automated agent acting for a person or business under a scoped budget.

**The three accounts**

| Account | What it is | MVP representation |
|---|---|---|
| **Main** | Spendable tUSD8 | Wallet balance (`balanceOf`) |
| **Savings** | Set-aside tUSD8, instant in/out | Mocked vault balance; later a vault contract |
| **External** | Another wallet, merchant, or agent | Address / contact / merchant profile |

**Principles**

1. **Money is the interface.** The amount is always the largest thing on screen.
2. **One primary action per screen.** Everything else is secondary or a sheet.
3. **No surprise signatures.** Every wallet prompt is preceded by a plain-language review.
4. **Never dead-end.** Every error has a next step; every pending state has a timeout message.
5. **Honest by design.** Testnet is labelled, fees are shown, savings yield is not faked, approvals are never unlimited.
6. **The wow is earned.** The aurora appears when money moves, not as decoration on every card.

---

## 3. Design system

### 3.1 Color

Dark is the default. Light is a token swap, not a second design.

| Token | Dark | Light | Use |
|---|---|---|---|
| `--pay-bg` | `#1B1C1F` | `#F4F5F7` | App background |
| `--pay-surface` | `#000000` | `#FFFFFF` | Primary card |
| `--pay-surface-2` | `#17181B` | `#F7F7F9` | Nested surfaces, inputs |
| `--pay-surface-3` | `#232428` | `#EFEFF3` | Hover, chips |
| `--pay-ink` | `#FFFFFF` | `#0A0A0B` | Primary text |
| `--pay-sub` | `#9A9AA0` | `#6E6E76` | Secondary text (≥4.5:1) |
| `--pay-faint` | `#5A5A60` | `#A0A0A8` | Disabled, hints |
| `--pay-line` | `#26272B` | `#E7E7EC` | Dividers, borders |
| `--pay-accent` | `#0A7CFF` | `#0A7CFF` | Primary action, focus |
| `--pay-accent-ink` | `#FFFFFF` | `#FFFFFF` | Text on accent |
| `--pay-up` | `#4CC35F` | `#17913A` | Money in |
| `--pay-down` | `#FF5B5B` | `#D92D3A` | Money out |
| `--pay-warn` | `#FFA768` | `#B45309` | Limits, permissions, caution |
| `--pay-info` | `#60F2FF` | `#007A8A` | Network / system info |
| `--pay-aurora-1` | `#05061A` | — | Send screen base |
| `--pay-aurora-2` | `#4B5CFF` | — | Send glow |
| `--pay-aurora-3` | `#DFE4FF` | — | Send highlights |

**Rules**

- Net flow, not price movement: a stablecoin does not "go up 1.47%". The delta chip says `+12.40 today` (net in) or `−8.00 today` (net out).
- Green/red are never the only signal: pair with a signed amount and an arrow.
- Amber is the permission color. Blue is the money color. Never use amber for ordinary errors.
- The aurora gradient is scoped to `/send/review`, `/send/[id]`, and the splash mark. Nowhere else.

### 3.2 Type

| Role | Face | Size / weight | Notes |
|---|---|---|---|
| Display balance | Inter | 34 → 44px, 500, `-0.035em`, tabular | `clamp(34px, 9vw, 44px)` |
| Amount input | Inter | 42px, 500, tabular | Caret in accent |
| Receipt amount | Inter | 48px, 600, tabular | |
| Screen title | Inter Tight | 28–32px, 700 | |
| Button | Inter | 17–19px, 600 | |
| Body | Inter | 15px, 400 | |
| Label | Inter | 13–14px, 500 | Sub color |
| Address / hash | JetBrains Mono | 12–13px | Truncate with copy |
| Eyebrow | Inter | 11–12px, 600, `0.12em`, uppercase | Only on secondary pages |

### 3.3 Shape, spacing, elevation

- Radii: `32` card, `28` mobile card, `22` pill, `18` chip, `14` input/menu row, `999` capsule.
- Spacing: 4px base; card padding 24px (20px on mobile); screen gutter 20px (24px desktop).
- Elevation: cards sit on the background with a 1px line and a soft shadow. Only sheets and the send tray get a real shadow.
- No glassmorphism except the send tray, where it is functional (the "surface" the money lifts from).

### 3.4 Motion

| Token | Value | Use |
|---|---|---|
| `--t-press` | 150ms | Button press, hover |
| `--t-base` | 240ms | Menus, toggles, chips |
| `--t-view` | 450ms | View rise / height morph |
| `--t-spring` | 550ms `cubic-bezier(.3,1.25,.4,1)` | Slider snap, sheet |
| `--t-odometer` | 900ms `cubic-bezier(.16,1,.3,1)` | Balance / price roll |
| `--t-slow` | 1.6s linear | Pending shine |
| `--ease-out` | `cubic-bezier(.2,.8,.2,1)` | Default |

- Enter: opacity 0→1, translateY 8–10px→0.
- Success: pop 0.5s spring + check draw 0.7s + one ring expansion (1.35s).
- Respect `prefers-reduced-motion`: no odometer, no shine, no ring; state changes are instant fades.
- Haptics: 10ms on swipe arm, 20ms on release, success pattern on receipt (mobile only, off by default in Settings).

### 3.5 Iconography and imagery

- 24px, 1.5px stroke, rounded joins; filled variants only for the active tab.
- A custom tUSD8 mark: a blue coin with a subtle `8` cut-out. Reuse one asset everywhere.
- People get avatars (initials fallback, generated color from address). Merchants get logos. Agents get a distinct geometric mark.
- Empty states use line illustrations, not emoji.

### 3.6 Component inventory

| Component | Source | Notes |
|---|---|---|
| `AppShell` | new | Safe areas, bottom nav (mobile) / top nav (desktop) |
| `BalanceCard` | `.bc-card`, `.bc-top`, `.bc-amt`, `.bc-chip`, `.bc-acts` | Dashboard hero |
| `AccountPill` | `.bc-cur`, `.bc-menu` | Main / Savings menu with balances |
| `OdometerAmount` | `.bc-amt .col` | Rolls on mount and on balance change; `aria-label` carries the final value |
| `DeltaChip` | `.bc-chip` | Signed net flow, arrow, `today` |
| `ActionPair` | `.bc-acts`, `.bc-btn` | `Send` primary, `Move` dark |
| `MoneyInput` | `.bc-entry`, `.bc-hint` | 42px, symbol + input, validation hint |
| `QuickAmounts` | `.bc-quick` | 5 / 10 / 25 / Max |
| `SlideToConfirm` | `.ss-pill`, `.slider-track` | Shared by send and move; keyboard fallback |
| `DetailRows` | `.ss-rows` | From / Fee / Arrives |
| `ConfirmHero` | `.ss-who`, `.ss-av`, `.ss-amt`, `.ss-note` | Recipient + amount |
| `SendAurora` | `.ss-foot`, `.ss-pool`, `.ss-tray`, `.ss-gl` | Scoped to send |
| `SendingState` | `.ss-sendtitle`, `.ss-arrow` | Phase copy + light trail |
| `ReceiptSuccess` | `.ss-done`, `.ss-check`, `.ss-ring` | Receipt header |
| `MoveWidget` | `.transfer-widget`, `.details-card` | Savings transfer |
| `AccountSwap` | `.exchange-pill` | Main ⇄ Savings, no FX |
| `Sparkline` | `.tch-plot` | Net flow / savings growth |
| `RangeTabs` | `.tch-ranges` | 1D / 1W / 1M / All |
| `Sheet`, `Toast`, `EmptyState`, `Skeleton`, `ErrorNotice` | new | Shared |
| `NetworkChip`, `TestnetBadge`, `CopyField`, `QRCode` | new | Trust + deposit |
| `ActivityRow`, `ActivityList`, `FilterTabs` | new | Activity |
| `PermissionSheet`, `SessionCard`, `LimitMeter` | Phase 2 | Platform surfaces |

---

## 4. Information architecture

### 4.1 Route map

```
/                          Dashboard (protected; redirects to /welcome)
/welcome                   Onboarding (3–4 slides)
/connect                   Authentication
/send                      Recipient picker
/send/amount               Amount + note
/send/review               Immersive confirm (swipe)
/send/[id]                 Sending → receipt
/savings                   Savings overview
/savings/move              Move Main ⇄ Savings
/add                       Deposit hub
/add/receive               QR + address + amount request
/add/faucet                Testnet faucet
/activity                  Activity list
/activity/[id]             Transaction detail / receipt
/settings                  Profile + preferences
/settings/network          Network switcher
/settings/security         Sessions + limits (Phase 2)
/settings/apps             Connected apps & agents (Phase 2)
/setup                     Developer setup checker
/checkout                  Developer checkout demo
/docs                      Developer docs
```

`/receipts/[orderId]` stays as the canonical on-chain receipt and is linked from `/send/[id]`. Do not duplicate verification logic.

### 4.2 Navigation model

- **Mobile:** bottom tab bar — Home, Activity, Savings, Settings. `Send` and `Move` are card actions, not tabs. Detail flows push a full-screen route with a back chevron.
- **Desktop:** a left rail (240px) with the same four items, the balance card at the top, and a two-column content area. Focused flows (send review, receipt) stay as a centered 456px card to preserve the drama.
- **Browser back** must always work. Sheets are routes where possible (`?sheet=...` fallback), not unrecoverable modals.

### 4.3 Data model (mock first)

```ts
type Account = { id: "main" | "savings"; label: string; address?: Address; balance: bigint; decimals: number };
type Contact = { id: string; name: string; handle?: string; address: Address; avatar?: string; verified?: boolean };
type TxnKind = "send" | "receive" | "move-in" | "move-out" | "deposit";
type TxnStatus = "draft" | "review" | "signing" | "submitting" | "confirming" | "done" | "failed";
type Txn = {
  id: string; kind: TxnKind; status: TxnStatus;
  account: Account["id"]; counterparty?: Contact;
  amount: bigint; note?: string; fee?: bigint;
  txHash?: Hash; orderId?: Hex; createdAt: number; error?: string;
};
```

- `lib/pay/mock.ts` holds demo balances, contacts, and activity for UI work.
- `lib/pay/store.tsx` is a small context/reducer for balances and the active transfer. Swap it for wagmi hooks later without changing screens.
- Formatting lives in `lib/pay/format.ts`: 6 decimals, tabular, `1,284.50`, never more than 2 visible decimals in the hero.

---

## 5. Flows, screen by screen

### 5.0 Flow map

```
First run
  Splash ─▶ Onboarding ─▶ Connect ─▶ Network ─▶ Ready ─▶ Dashboard
Returning
  Splash ─▶ Dashboard            (or ─▶ Connect if disconnected)

Dashboard
  ├─▶ Send ─▶ Recipient ─▶ Amount ─▶ Review ─▶ [swipe] ─▶ Sending ─▶ Receipt ─▶ Dashboard
  │             └─▶ Scan / Paste / Contact
  ├─▶ Move ─▶ Main ⇄ Savings ─▶ [slide] ─▶ Success ─▶ Dashboard
  ├─▶ Add money ─▶ Receive (QR/address/request)
  │              ├─▶ Faucet ─▶ Waiting ─▶ Funded
  │              └─▶ On-ramp (mainnet, disabled)
  ├─▶ Activity ─▶ Detail / Receipt ─▶ Explorer
  └─▶ Settings ─▶ Network / Appearance / Security
                                    └─▶ Sessions, limits, apps, agents   (Phase 2)
```

Every branch returns to the dashboard or the activity list. No flow ends on a dead screen.

### 5.1 Splash

**Goal:** feel like a money app opening, not a website loading.

```
┌──────────────────────────┐
│                          │
│        ◉  (aurora)       │
│        Aevum Pay         │
│   tUSD8 on Aevum         │
│                          │
│   ———  (progress)        │
└──────────────────────────┘
```

- Duration: 900–1400ms, never blocking real work.
- Prefetch: session (wagmi reconnect), balances, contacts, last activity.
- Exit: fade/scale into the next screen. No spinner.
- Routing: returning + connected → `/`; first run → `/welcome`; returning but disconnected → `/connect`.
- Reduced motion: static mark, 300ms fade.

### 5.2 Onboarding

**Goal:** explain the product in 15 seconds and get consent to the testnet.

**Slide 1 — Send**
> **Money that moves like a message.**
> Send tUSD8 to anyone on Aevum. No bank hours, no forms.

**Slide 2 — Save**
> **Put money aside without leaving.**
> Move tUSD8 to Savings in one slide. Move it back just as fast.

**Slide 3 — Control**
> **Your keys. Your rules.**
> Every payment is reviewed and signed by you. Scoped sessions and limits arrive next.

**Slide 4 — Testnet notice**
> **This is Aevum Testnet.**
> tUSD8 here is test money. It has no real value. Get some free from the faucet.

```
┌──────────────────────────┐
│  Skip                    │
│                          │
│      (illustration)      │
│                          │
│  Money that moves        │
│  like a message.         │
│                          │
│  Send tUSD8 to anyone…   │
│                          │
│  ● ○ ○ ○                 │
│  [   Get started    ]    │
│  I already have a wallet │
└──────────────────────────┘
```

- Horizontal scroll-snap, progress dots, swipe or arrow keys.
- `Get started` → `/connect`. `I already have a wallet` → `/connect?mode=returning`.
- Skip is allowed; the dashboard shows a "Get test tUSD8" banner until funded.
- Copy is short, concrete, no "revolutionary" language.

### 5.3 Authentication

**Goal:** connect a wallet with zero confusion about network or custody.

**Step 1 — Choose**
```
┌──────────────────────────┐
│  ←                       │
│  Connect your wallet     │
│  Aevum Pay never holds   │
│  your funds.             │
│                          │
│  [ Browser wallet     ]  │
│  [ WalletConnect      ]  │
│  [ Coinbase Wallet    ]  │
│                          │
│  What is a wallet?  ›    │
└──────────────────────────┘
```

**Step 2 — Network**
- Detect chain. If not Aevum testnet: one screen, one button:
  > **One more step.** Aevum Pay runs on Aevum Testnet (44005). Add or switch network in your wallet.
  > `[ Switch to Aevum Testnet ]`
- Auto-add the chain if unknown. Show a "check your wallet" banner with the wallet name.
- Never let the user proceed on the wrong chain; show balances as `—` instead of a wrong number.

**Step 3 — Ready**
- Check draw + `You're in.` + `[ Go to dashboard ]`.
- If the wallet is new and has no tUSD8: `Your wallet is ready. Add test tUSD8 →`.

**Returning user**
- `Welcome back` + wallet address + `[ Continue ]`.
- Allow "Use a different wallet".

**Demo mode (for judges/screenshots)**
- A clearly labelled `Explore demo` link on `/connect`; banner persists: `Demo · no transactions are sent`.
- Never mix demo balances with real on-chain balances silently.

**Error states**
- User rejected connection → inline, not a toast: "No problem. You can connect anytime."
- Wallet not detected → "Install a wallet" link + WalletConnect fallback.
- Network switch rejected → stay on the step, explain why it matters.
- RPC down → "Aevum is not responding. Try again." with retry.

**Phase 2 auth:** passkey/smart-account creation is designed but not promised, because the challenge explicitly does not support a bundler/paymaster. See §8.

### 5.4 Dashboard

**Goal:** answer "how much, what changed, what can I do" in one glance.

```
┌────────────────────────────────────────┐
│  ●  Aevum Testnet            ◐  avatar │
│                                        │
│  Main · tUSD8                  [Main ▾]│
│  1,284.50                              │
│  +12.40 today                          │
│                                        │
│  [      Send       ] [     Move     ]  │
│                                        │
│  Savings                        420.00 │
│  Set aside · instant       [Move →]    │
│                                        │
│  Recent                          See all│
│  ◉ Kabir M.      −86.50   Concert      │
│  ◉ Deposit      +200.00   Faucet       │
│  ◉ Savings      −50.00    Move in      │
└────────────────────────────────────────┘
```

**Anatomy**

- **Top bar:** network chip (`Aevum Testnet`, green dot), notification bell (Phase 2), avatar → Settings.
- **Balance card (from `balance.html`):**
  - Label `Main · tUSD8`.
  - Odometer amount; `aria-label="Main balance 1,284.50 tUSD8"`.
  - **Account pill** replaces the currency pill: `Main ▾` opens a 210px menu with Main and Savings, each showing its balance and a check.
  - Delta chip: `+12.40 today` / `−8.00 today` / `No change today`.
  - `Send` (blue) and `Move` (dark). Both 56–64px tall.
  - A small `+` icon button in the label row opens `/add`.
- **Savings card:** balance, one-line description, `Move →`. Do not show an APY unless a real yield source exists.
- **Recent activity:** 3–5 rows, each with avatar/icon, name, signed amount, note, status dot. `See all` → `/activity`.
- **Zero state:** if Main = 0, the balance card shows `0.00` and a single `Get test tUSD8` button instead of the action pair. This is the most important onboarding moment.
- **Loading:** skeleton shapes, not "Checking your balance…" forever. The HTML's shine text is for pending transactions, not initial loads.
- **Refresh:** pull-to-refresh on mobile; refetch on focus; optimistic balance update after send with a "pending" marker.

**Desktop**

```
┌──────────┬───────────────────────────────┬──────────────┐
│  rail    │  Balance card                 │  Recent      │
│  Home    │  actions                      │  activity    │
│  Activity│                               │              │
│  Savings │  Savings card                 │  Insights    │
│  Settings│                               │  (sparkline) │
└──────────┴───────────────────────────────┴──────────────┘
```

**Micro-interactions**
- Balance rolls when it changes (900ms), with the old value sliding up.
- Press states scale to 0.97; no hover-only affordances.
- Account switch re-renders the amount with a 450ms rise; the card height does not jump.

### 5.5 Send (P2P)

**Flow:** `Send` → recipient → amount → review → swipe → sending → receipt.

#### 5.5.1 Recipient

```
┌──────────────────────────┐
│  ←  Send tUSD8           │
│  [ Search name or 0x… ]  │
│                          │
│  Scan QR        Paste    │
│                          │
│  Recent                  │
│  ◉ Kabir M.   0x71…4f2   │
│  ◉ Aisha K.   0x2c…9a1   │
│                          │
│  Contacts            +   │
└──────────────────────────┘
```

- Resolve: saved contact, recent counterparty, raw address, QR (camera permission handled gracefully).
- Validate checksum, reject the zero address, warn on self-send, warn on a contract address.
- New address → `First time sending here` note, not a scary modal.
- Empty search → "No one matches. Paste an address or scan a QR."
- Phase 2: verified handles / merchant identities appear here with a badge.

#### 5.5.2 Amount

```
┌──────────────────────────┐
│  ←  To Kabir M.      ✎   │
│                          │
│  tUSD8                   │
│  86.50                   │
│  Available 1,284.50      │
│                          │
│  [5] [10] [25] [Max]     │
│                          │
│  Note  Concert tickets   │
│                          │
│  Fee            Free     │
│  Arrives        Instant  │
│                          │
│  [      Review      ]    │
└──────────────────────────┘
```

- `MoneyInput` from `balance.html`: 42px, symbol/ticker, caret accent, 6-decimal validation, no leading zeros.
- `Max` = balance (fee is free in gasless mode).
- Quick chips are contextual: 5 / 10 / 25 / Max; hide a chip that exceeds the balance.
- Note is optional, 80 chars, appears on the receipt and in activity.
- Inline validation: `You don't have enough tUSD8.` + `Add money` link.
- Primary CTA disabled until amount > 0 and ≤ balance.

#### 5.5.3 Review (the signature screen)

Reuse `send.html` almost verbatim, with our tokens and real data.

```
┌──────────────────────────┐
│      Confirm payment     │
│                          │
│          ◉               │
│      To Kabir M.         │
│        86.50             │
│     Concert tickets      │
│                          │
│  From       Main         │
│  Fee        Free         │
│  Arrives    Instant      │
│                          │
│   ╭──────────────────╮   │
│   │  ↑  Swipe to send│   │
│   ╰──────────────────╯   │
└──────────────────────────┘
```

- Immersive dark-navy background, aurora at the bottom, recipient above the fold.
- Amount is the hero; cents are slightly dimmed (from the HTML).
- `From` is the selected account; `Fee` is `Free` in gasless mode, otherwise `≈ 0.0001 tQDAY`.
- **Swipe:** 380px capsule, drag with direct manipulation, arm at 65%, release at 85%, spring snap. Copy changes `Swipe to send` → `Release to send`.
- **Accessibility fallback:** `Or hold to send` button (600ms hold) and `Enter`/`Space` hold. Never swipe-only.
- **Cancel:** `×` top-right or browser back; nothing is signed until release.
- **Safety:** if the relayer is unavailable, show `Network fee` and require the normal wallet confirmation. Never silently change the mode.
- **Reduced motion:** no aurora animation, no trail; a simple progress bar under the capsule.

#### 5.5.4 Sending

States and copy:

| Phase | Copy | Duration / trigger |
|---|---|---|
| Signing | `Check your wallet…` | Wallet prompt open |
| Submitting | `Sending…` (shine) | Relay request in flight |
| Confirming | `Confirming on Aevum…` | Tx submitted |
| Slow | `Still working. This can take a few seconds.` | After 8s |
| Success | `Sent` + receipt | Receipt status success |
| Failure | Reason + `Try again` / `Back to review` | Any error |

- The HTML's arrow/light trail plays once, then settles into a soft float.
- Do not allow a second submit while in flight. Idempotency is keyed by `orderId`; if the receipt is unknown, check `isPaid` before retrying.
- If the user backgrounds the app, the flow resumes on `/send/[id]` with the last known state.

#### 5.5.5 Receipt

From `send.html`'s `.ss-done`:

```
┌──────────────────────────┐
│         ✓ (ring)         │
│         86.50            │
│      Paid to Kabir M.     │
│    Dec 9, 2026 · 14:32   │
│                          │
│  [ View on explorer ]    │
│  [ Save contact ]        │
│  [ Send again ]          │
│                          │
│  Done                    │
└──────────────────────────┘
```

- Check draws once; one ring expands and fades; no confetti.
- `Paid to` uses the saved contact name or a shortened address.
- Actions: explorer (if available), copy tx, share receipt, save contact, send again, done.
- The receipt is also reachable later from Activity and from `/receipts/[orderId]` (verification stays on-chain).
- Failure receipt: amber/red mark, `Nothing left your balance`, reason, retry.

#### 5.5.6 Request money (small variant)

- Dashboard `+` sheet → `Request`.
- Amount + note → QR + share link.
- Incoming state: "Waiting for payment" with a subtle pulse; poll/refresh; success uses the receipt pattern.
- Phase 2: request links can carry a merchant identity and an expiry.

### 5.6 Move to Savings

**Flow:** `Move` (or Savings tab) → move screen → slide → success.

```
┌──────────────────────────┐
│  ←  Move to savings      │
│                          │
│  From  [ Main ▾ ]   ✎    │
│        1,284.50          │
│         ⇅                │
│  To    [ Savings ▾ ]     │
│        420.00            │
│                          │
│  Amount                  │
│  50.00                   │
│  [25] [50] [100] [Max]   │
│                          │
│  Instant · Free          │
│                          │
│  ╭──────────────────╮    │
│  │  →  Slide to move │    │
│  ╰──────────────────╯    │
└──────────────────────────┘
```

- `From`/`To` are account selectors, not people. The `⇅` button swaps direction.
- Default: Main → Savings. From the Savings tab, default Savings → Main with `Move back`.
- Show `After move` balances under each account; no surprises.
- No FX pill. The divider pill says `Instant · Free` (or `1–2s` if it is a contract call).
- `Max` respects the source balance; never allow negative.
- Slide-to-move uses the `transfer.html` morph: thumb arrow → check, track success text, card content cross-fades to a success summary with both new balances.
- Success: `Moved 50.00 to Savings` + `[ Done ]` + `[ Move back ]`.
- If Savings is a vault later: show the vault address and a one-line "Held in a vault contract" disclosure. If it is not yield-bearing, call it **Savings**, not **Earn**.

### 5.7 Deposit / Add money

**Flow:** `+` → hub → Receive / Faucet / From wallet / On-ramp.

```
┌──────────────────────────┐
│  ←  Add money            │
│                          │
│  [  Receive tUSD8     ]  │
│  QR, address, request    │
│                          │
│  [  Get test tUSD8    ]  │
│  Aevum faucet · free     │
│                          │
│  [  From another wallet] │
│  Send to your address    │
│                          │
│  [  Card or bank      ]  │
│  Coming to mainnet       │
└──────────────────────────┘
```

**Receive screen**

- QR of the address, full address with `Copy`, `Share` (Web Share API with clipboard fallback).
- Optional amount + note → encoded request link.
- Network guard: `Only send tUSD8 on Aevum Testnet (44005). Other assets can be lost.`
- `I've sent it` → poll balance for ~60s, show `Waiting…` then success or "Not yet. Check the tx hash."

**Faucet screen**

- The real testnet source: copy address, open the QDay Discord (`/faucet`) and web faucet, `Check again`.
- Steps, exactly as the README: verify in Discord, run `/faucet <address>`, 1 tQDAY + 5 tUSD8 once.
- Success: `5 tUSD8 added` + receipt-style confirmation.
- If the web faucet rejects the address, explain the mainnet-balance rule and link Discord.
- Never pretend a faucet succeeded. Poll the chain.

**Empty-state integration**

- Dashboard with 0 balance shows `Get test tUSD8` as the only primary action.
- After a successful deposit, the dashboard balance rolls and the recent list shows `Deposit +5.00`.

### 5.8 Activity and receipt

**Activity**

```
┌──────────────────────────┐
│  Activity                │
│  [All] [Sent] [Received] │
│  [Savings]               │
│                          │
│  Today                   │
│  ◉ Kabir M.   −86.50  ✓  │
│  ◉ Deposit   +200.00  ✓  │
│                          │
│  Yesterday               │
│  ◉ Savings    −50.00  ✓  │
└──────────────────────────┘
```

- Grouped by day; newest first; `+`/`−` and color; status (`Pending`, `Done`, `Failed`) as a small dot + label.
- Filters: All / Sent / Received / Savings. Search by name, note, address, tx hash.
- Row tap → detail sheet with amount, counterparty, note, fee, date, status, tx hash, explorer, `Copy`, `Share`, `Report`.
- Empty: `No payments yet.` + `Send tUSD8` CTA.
- Loading: 5 skeleton rows. RPC error: `Couldn't load activity.` + `Try again`.
- Pull-to-refresh; keep the old list visible while refreshing.
- Desktop: table-like rows with the same visual language; no dense developer table.
- The `Paid` event remains the source of truth; the UI never claims "settled" until the amount is verified.

### 5.9 Settings

```
┌──────────────────────────┐
│  Settings                │
│                          │
│  ◉ 0x71…4f2       Copy   │
│     Aevum Testnet        │
│                          │
│  Network             ›   │
│  Appearance          ›   │
│  Currency display    ›   │
│  Notifications       ›   │
│                          │
│  Security            ›   │
│  Connected apps      ›   │  ← Phase 2
│                          │
│  Get test tUSD8      ›   │
│  Developer tools     ›   │
│  Disconnect              │
└──────────────────────────┘
```

- **Profile:** avatar, address, copy, QR, network.
- **Network:** Aevum Testnet (default), Local fork, Local anvil. The dev options only appear when the build enables them.
- **Appearance:** System / Dark / Light; `Reduce motion`; `Haptics`.
- **Currency display:** `tUSD8` (default) or `USD` equivalent (display-only, no conversion transaction).
- **Security:** Phase 2 — sessions, limits, connected apps.
- **Developer tools:** `/setup`, `/checkout`, `/docs`, explorer links, contract addresses. Keep them out of the main nav.
- **Disconnect:** confirmation sheet, clears local session, returns to `/connect`.
- No "account deletion" theatre; it is a non-custodial wallet.

---

## 6. Edge cases and copy

| Case | Where | Copy | Behaviour |
|---|---|---|---|
| Not connected | Any protected route | `Connect a wallet to continue.` | Redirect to `/connect?next=…` |
| Wrong network | Dashboard / send | `Aevum Pay runs on Aevum Testnet.` | Block signing; one switch button |
| Zero balance | Dashboard | `Your wallet is empty.` `Get test tUSD8` | Replace the action pair |
| Insufficient balance | Amount | `You don't have enough tUSD8.` | Show shortfall + `Add money` |
| Invalid address | Recipient | `That address doesn't look right.` | Keep input; explain checksum |
| Self-send | Review | `You're sending to yourself.` | Allow with a note, or block? Default: block |
| New address | Review | `First time sending here.` | Info row, no modal |
| User rejects signature | Sending | `You cancelled. Nothing was sent.` | Back to review |
| Relayer busy | Sending | `Aevum is busy. Try again in a moment.` | Retry, idempotent |
| Tx reverted | Receipt | `The payment didn't go through. Nothing left your balance.` | Retry / back |
| Already paid | Send | `This payment was already made.` | Link to receipt; new order |
| RPC timeout | Activity / receipt | `Couldn't reach Aevum.` | Retry + explorer fallback |
| Pending > 30s | Sending | `Still confirming. You can close this; we'll keep checking.` | Persist state, notify later |
| Faucet empty / ineligible | Deposit | `The web faucet didn't pay this address.` | Discord steps + retry |
| Savings empty | Move | `Nothing in Savings yet.` | CTA `Move from Main` |
| Demo mode | Global | `Demo · no transactions are sent.` | Persistent banner |

**Copy rules**

- Speak in outcomes: `Paid Kabir`, not `Transaction submitted`.
- Use `tUSD8`, never `USD8`, `TUSD`, or `$` alone in the ticker.
- One sentence per error; the action is a button, not a paragraph.
- No exclamation marks, no "Oops", no emoji.

---

## 7. Build plan

### Phase 0 — Foundations (1–2 days)

- Extract tokens and base styles into `web/src/app/pay.css` (or extend `globals.css` with a `.pay` scope).
- Create `(pay)` route group with its own layout; move the global `Header` into the docs/marketing layout.
- Build `AppShell`, bottom nav, desktop rail, `Sheet`, `Toast`, `EmptyState`, `Skeleton`, `Motion` utilities.
- Add `lib/pay/format.ts`, `lib/pay/mock.ts`, `lib/pay/store.tsx`, `lib/pay/contacts.ts`.
- Add the `prefers-reduced-motion` and safe-area foundations.

**Done when:** any route can render inside the shell on 390px and 1440px with the correct nav and tokens.

### Phase 1 — Entry (2–3 days)

- `/welcome`, `/connect`, splash overlay.
- RainbowKit restyled; network guard; demo mode.
- Redirect logic and session restore.

**Done when:** a new wallet can go splash → onboarding → connect → switch network → dashboard without reading docs.

### Phase 2 — Dashboard (2–3 days)

- `BalanceCard`, `AccountPill`, `OdometerAmount`, `DeltaChip`, `ActionPair`.
- Savings card, recent activity, zero state, skeletons, error state.
- Network chip and profile entry.

**Done when:** the dashboard matches `balance.html`'s feel, with real and mock data, and every action leads somewhere.

### Phase 3 — Send (3–4 days)

- Recipient, amount, review, sending, receipt.
- `SlideToConfirm` with keyboard/hold fallback.
- Aurora + trail + receipt animation; reduced-motion variant.
- Wire gasless relay, `isPaid` idempotency, error mapping.

**Done when:** a real tUSD8 payment completes on Aevum testnet and produces a receipt that survives a refresh.

### Phase 4 — Savings (2–3 days)

- Savings overview + `MoveWidget` + slide/success morph.
- Mock vault first; swap in the contract when ready.
- Balance refresh and activity entries.

**Done when:** Main → Savings → Main round-trips with correct balances and entries.

### Phase 5 — Deposit (2–3 days)

- Add-money hub, receive QR/copy/share, faucet steps, polling.
- Empty-state funnel from dashboard.

**Done when:** a zero-balance wallet can get test tUSD8 and see the balance update without a manual refresh.

### Phase 6 — Activity, receipt, settings (2–3 days)

- Activity list, filters, detail sheet.
- Receipt page redesign; reuse on-chain verification.
- Settings + developer tools + disconnect.

**Done when:** every payment is findable, searchable, and verifiable from the UI.

### Phase 7 — Platform integration surfaces (design + mock, 3–4 days)

- Permission sheet, sessions list, limit meters, identity cards, merchant/agent surfaces.
- See §8. Contract work is separate and gated on platform support.

### Phase 8 — Polish and QA (2 days)

- Keyboard, focus, screen reader, contrast, reduced motion.
- 360 / 390 / 768 / 1440 layouts; long names, huge numbers, 6-decimal edge cases.
- Playwright: onboarding, send, move, deposit, failure paths.
- Visual snapshots of the four signature screens.

**Suggested file layout**

```
web/src/app/(pay)/layout.tsx
web/src/app/(pay)/page.tsx
web/src/app/(pay)/welcome/page.tsx
web/src/app/(pay)/connect/page.tsx
web/src/app/(pay)/send/page.tsx
web/src/app/(pay)/send/amount/page.tsx
web/src/app/(pay)/send/review/page.tsx
web/src/app/(pay)/send/[id]/page.tsx
web/src/app/(pay)/savings/page.tsx
web/src/app/(pay)/savings/move/page.tsx
web/src/app/(pay)/add/page.tsx
web/src/app/(pay)/add/receive/page.tsx
web/src/app/(pay)/add/faucet/page.tsx
web/src/app/(pay)/activity/page.tsx
web/src/app/(pay)/activity/[id]/page.tsx
web/src/app/(pay)/settings/page.tsx
web/src/components/pay/*
web/src/lib/pay/*
```

> Before writing Next.js code, read the bundled guide in `web/node_modules/next/dist/docs/` as `web/AGENTS.md` requires; this version has breaking changes.

---

## 8. Phase 2 — Idiomatic platform integration (UI surfaces)

This is where the app stops being a demo wallet and starts being infrastructure. The surfaces below are designed now, built after the core money flows. **Be honest about platform support:** the challenge does not provide an official bundler/paymaster, ERC-8004 is not open, and budgets/expiry/revoke must live in our own contracts. The UI should say what is real, and never imply a capability the chain does not have.

### 8.1 Smart accounts

**Surfaces**

- `Settings → Account`: account type (`Wallet` or `Smart account`), address, signers, recovery, `Upgrade`.
- `Upgrade` flow: explain benefits (session keys, recovery, batched payments), show the new address, require a hold-to-confirm.
- Recovery sheet: guardians/passkey, `Test recovery`, timelock.
- A small `Smart account` badge on the profile and in receipts.

**UX rules**

- Never change the address silently. Show old → new and what moves.
- If account abstraction is unavailable on the network, the entry is `Coming to Aevum` with a "Notify me" state, not a broken button.
- Keep the EOA path fully usable. Smart accounts are an upgrade, not a requirement.

### 8.2 Scoped session keys

**Surfaces**

- `Settings → Connected apps & agents`: list of active sessions with identity, scope summary, spend progress, expiry, `Pause` / `Revoke`.
- `Create session` sheet:
  1. Who: app/agent identity (name, logo, operator, verified badge).
  2. What: permissions — `Pay merchants`, `Send to contacts`, `Move to savings`, `Request only`.
  3. Limits: per-transaction, daily, weekly, total; asset = tUSD8.
  4. Where: allowed merchants/categories or any; allowed recipients.
  5. When: expiry (1 hour / 1 day / 7 days / 30 days / custom).
  6. Review: a consent summary in plain language + hold-to-approve.
- `Session detail`: spend meter, recent actions, `Revoke now` (danger), audit trail export.

**Visual language**

- Amber border and a key/shield icon for anything permissioned.
- A scope is a chip, not a paragraph: `Pay merchants · up to 20 tUSD8/day · expires in 7 days`.
- The revoke action is a two-step hold; never a single tap.

### 8.3 Spending limits and budgets

**Surfaces**

- `Limits` card on the dashboard when a session is active: a ring or bar per period, `12.40 of 20.00 used today`.
- `Settings → Security → Limits`: per-period caps, per-merchant caps, `Ask me above…` threshold.
- Over-limit flow: `This payment needs approval.` → approval sheet with the reason, current usage, and `Approve once` / `Approve and raise limit`.
- Notifications: 80% warning, limit reached, limit changed, session expired.
- Agent budgets: `Autopilot` rules with a monthly cap and a kill switch.

**Rules**

- Limits are enforced server/contract-side, not just hidden in the UI. The UI must show the enforcement point.
- Show remaining, not just spent. Show the reset time.
- Changing a limit is a signed action with a confirmation sheet.
- A limit is never "unlimited" by default; the default is a small number.

### 8.4 Identity primitives

**Surfaces**

- Profile: handle, display name, avatar, verified badge, address, `Share profile`.
- Contact/merchant cards: verified name, category, logo, `Pay` and `Request` actions.
- Send review: `Who you're paying` — name, handle, verified badge, first-time warning.
- Agent identity: operator, purpose, scope, `Managed by…`, audit link.
- Receipt: verified counterparty identity + on-chain proof.

**Rules**

- A badge means something specific: `Verified merchant`, `Verified agent`, `In your contacts`. Never a generic blue tick.
- Unknown addresses get a neutral, readable short address, not a fake name.
- Identity is display metadata; the address is always one tap away.

### 8.5 Merchant operations

**Surfaces**

- `Merchant` mode: payment links, invoice builder, QR stand, checkout preview, settlement account, recent sales.
- A public pay page that opens with the amount and a single `Pay` action, using the same review/swipe/receipt components.
- Payouts and refunds (later): status timeline, audit trail, export.
- Merchant identity in the consumer send flow.

### 8.6 Agent operations

**Surfaces**

- `Agents`: list of agents, their operator, scope, budget, last action, status.
- `Approval inbox`: payments waiting for a human, with reason and risk summary.
- `Autopilot`: rules such as "Pay this subscription up to 20 tUSD8/month", "Top up savings when Main > 100", with a simulation preview.
- `Activity`: agent actions are visually distinct (geometric avatar, `Agent` badge) and filterable.
- `Kill switch`: pause all agent sessions in one hold-to-confirm action.

### 8.7 Safety and trust patterns

- **Consent sheet** (OAuth-style) for every new session: plain language, scope chips, limit, expiry, revoke path.
- **Simulation preview** before an agent action: what will move, from where, to whom, worst case.
- **Revoke** is always visible, never buried; one hold.
- **Audit trail**: every session action is a row with time, amount, counterparty, status, and a receipt link.
- **Least privilege**: default deny, small caps, short expiry.
- **No unlimited approvals** anywhere in the UI; if a contract needs an allowance, it is exact and explained.

---

## 9. Risks and open decisions

| # | Decision | Recommendation | Why |
|---|---|---|---|
| 1 | Brand name | **Aevum Pay** | Clear, short, fits the receipt copy |
| 2 | Savings model | **Mock first, then a simple vault contract** | The UI can ship without pretending yield exists |
| 3 | Deposit scope | **Receive + faucet now; on-ramp designed/disabled** | Testnet has no real on-ramp; honesty matters |
| 4 | Auth | **Wallet connect now; passkey/smart account in Phase 2** | No official bundler/paymaster; don't promise it |
| 5 | Theme | **Dark-first, light tokens** | Matches the HTML and the existing app |
| 6 | Dev pages | **Move to Settings → Developer** | Consumers should not land on a setup checker |
| 7 | Currency pill | **Account selector (Main/Savings)** | tUSD8 is the only asset; accounts are the real choice |
| 8 | Navigation | **4 tabs, no FAB** | The card already owns the primary actions |
| 9 | Motion intensity | **High on send, quiet elsewhere** | The aurora stays special |
| 10 | Demo mode | **Explicit, labelled, no fake on-chain claims** | Judges need a reliable demo; trust needs honesty |

**Main UX risk:** the send flow is beautiful but slow if every step is a full screen. Mitigation: recipient + amount can be one scrolling screen on mobile, with review as the only committed full-screen moment.

**Main technical risk:** the savings balance is not on-chain yet. Mitigation: label it `Savings` and `Set aside`, store the mock in local state, and keep the vault swap behind one store interface.

**Main trust risk:** users may think tUSD8 is real money. Mitigation: a persistent `Aevum Testnet` chip, testnet copy on onboarding, and `Test money` in the deposit flow.

---

## 10. First design pass (what I would build next)

1. `BalanceCard` on the real dashboard with mock data — the fastest way to validate the design DNA.
2. `Send review` + `SlideToConfirm` on a real route — the signature interaction.
3. `MoveWidget` success morph — proves the second flow without new visuals.
4. `Receive` QR screen — completes the zero-to-funded loop.

If those four feel right, the rest of the app is repetition of the same primitives, and Phase 2 can reuse them for sessions, limits, and agents without inventing a second design language.
