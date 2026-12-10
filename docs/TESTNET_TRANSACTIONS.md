# Aevum Pay — Testnet Transaction Ledger

Chain: QDay Aevum testnet (`44005`) · Explorer: https://explorer-test.qday.info
Deployer wallet: `0x5030dbd1D5Fcd17695f01884bD641a6DDD407615` (key lives only in gitignored `contracts/.env` — never commit it)

Every on-chain transaction this project has sent on testnet, in order. Append new rows as they happen.
Fork (440050) and local-anvil activity is ephemeral and intentionally not listed here.

## 2026-12-09 — First funding and contract deployment

Funded once via the faucet (last allocation available — spent carefully, see balances below).

| # | Kind | Time (UTC) | Block | Tx | Amount / gas | Explorer |
|---|------|-----------|-------|----|--------------|----------|
| 1 | Faucet in — tQDAY | 2026-12-09 (reported) | — | `0x029d4db73302e6b9c3277191efc258aa6e3faed271eb82a597a9bf87238b7a82` | `+1 tQDAY` to deployer | [tx](https://explorer-test.qday.info/tx/0x029d4db73302e6b9c3277191efc258aa6e3faed271eb82a597a9bf87238b7a82) |
| 2 | Faucet in — tUSD8 | 2026-12-09 (reported) | — | `0x48b08cc1362a554253cbc03e0100535be8cb8bb5e47542aeea8f691e79795272` | `+5 tUSD8` to deployer | [tx](https://explorer-test.qday.info/tx/0x48b08cc1362a554253cbc03e0100535be8cb8bb5e47542aeea8f691e79795272) |
| 3 | Deploy `SessionVault` | 2026-12-09 16:26 | 5,295,541 | `0x1a967aaf786b128111e269d2a7ba41b35cc7b87641bea67c32a28f174b45104f` | gas 1,228,582 @ 1 gwei = 0.001228582 tQDAY | [tx](https://explorer-test.qday.info/tx/0x1a967aaf786b128111e269d2a7ba41b35cc7b87641bea67c32a28f174b45104f) |
| 4 | Deploy `AevumNames` | 2026-12-09 16:26 | 5,295,541 | `0x7e0841b54d0d031d76ab63d13dba0339104c1ffcd0a38b80be4dc5c2111fdf55` | gas 1,853,353 @ 1 gwei = 0.001853353 tQDAY | [tx](https://explorer-test.qday.info/tx/0x7e0841b54d0d031d76ab63d13dba0339104c1ffcd0a38b80be4dc5c2111fdf55) |
| 5 | Claim handle `@ada` (`AevumNames.claim`) | 2026-12-09 | 5,295,581 | `0xa33a0ed910aa25fce4f95e4857db23764330b9d8054e199504ee1971547b9083` | gas 143,652 @ 1 gwei = 0.000143652 tQDAY | [tx](https://explorer-test.qday.info/tx/0xa33a0ed910aa25fce4f95e4857db23764330b9d8054e199504ee1971547b9083) |

Deployed contracts (verified on-chain after broadcast):

- `SessionVault`: `0xab550db965a24184AabE7aE52D682F68314BdcF4` — `token()` returns tUSD8 `0x456569838f1d43009A91ebA4263147Afd7233483`
- `AevumNames`: `0x771b95d4e5a3c64FaeA479a5A6f3Db478545B449` — wired into the web app as `NEXT_PUBLIC_NAMES_AEVUM`
- `@ada` resolves to the deployer wallet (`resolve("ada")` verified on-chain). Handle token id: `0x24594aaefd000e9143d29865ad2d4b1f7dd92f11bfe9f1700101dc459f655501`

Balances after tx #5 (deployer):

- tQDAY: `0.996774413` (996,774,413,000,000,000 wei) — total gas spent `0.003225587 tQDAY`
- tUSD8: `5` (untouched)

## 2026-12-10 — Agent session demo (SessionVault)

End-to-end proof of the agent spending-cap flow on testnet. Owner (deployer) funded a session for a
fresh agent wallet (`0x065Ce2B32d8c304F4B8bb116079Bbf19A23f6D2b`) with caps: 0.5 tUSD8/payment,
1/day, 1 total, 1-hour expiry, allowlist with one recipient
(`0x576Dcd0b576e4FCA2238F6348E87c27AC780e9d1`). Agent/recipient keys live only in gitignored
`contracts/.env` (`AGENT_*`, `RECIPIENT_*`).

| # | Kind | Time (UTC) | Block | Tx | Amount / gas | Explorer |
|---|------|-----------|-------|----|--------------|----------|
| 6 | `tUSD8.approve` (vault) | 2026-12-10 | 5,345,000 | `0xc173da468d096aad2a2657cad98ab67263624c6831a00ed08691761d01ce9278` | approve 1 tUSD8 | [tx](https://explorer-test.qday.info/tx/0xc173da468d096aad2a2657cad98ab67263624c6831a00ed08691761d01ce9278) |
| 7 | `SessionVault.deposit` | 2026-12-10 | 5,345,010 | `0x74aa2f3953935aa11e4b9888edc6cdfbdda8577a1f4bfccd32613aed272fee5f` | deposit 1 tUSD8 | [tx](https://explorer-test.qday.info/tx/0x74aa2f3953935aa11e4b9888edc6cdfbdda8577a1f4bfccd32613aed272fee5f) |
| 8 | `SessionVault.createSession(#1)` | 2026-12-10 | 5,345,019 | `0x9c12a1665debfe7786896182544a60d2995c0d0f4d8b5a0ecaabd579225a78c3` | caps 0.5 / 1 / 1, expiry +1h | [tx](https://explorer-test.qday.info/tx/0x9c12a1665debfe7786896182544a60d2995c0d0f4d8b5a0ecaabd579225a78c3) |
| 9 | `SessionVault.setRecipient(#1)` | 2026-12-10 | 5,345,026 | `0x40b78b12b8bb1dbba6fcdf08fb9587e9ea94ee8dac6ead1ad004a7312cef0d6a` | allowlist recipient | [tx](https://explorer-test.qday.info/tx/0x40b78b12b8bb1dbba6fcdf08fb9587e9ea94ee8dac6ead1ad004a7312cef0d6a) |
| 10 | Fund agent gas | 2026-12-10 | — | `0xf12d4529759b9e2653fd6680b56c98b0091c29fa95769e6344c68cad78991b7b` | +0.01 tQDAY to agent | [tx](https://explorer-test.qday.info/tx/0xf12d4529759b9e2653fd6680b56c98b0091c29fa95769e6344c68cad78991b7b) |
| 11 | Agent pays (`SessionVault.pay`, `Drawn`) | 2026-12-10 | 5,345,044 | `0x35c2a6666a1f9b9b4d8c8cb9ecf590a282f7a87416ab5007efb3adb649a3170a` | 0.25 tUSD8, memo "API credits - agent session demo" | [tx](https://explorer-test.qday.info/tx/0x35c2a6666a1f9b9b4d8c8cb9ecf590a282f7a87416ab5007efb3adb649a3170a) |
| 12 | Owner revokes session #1 | 2026-12-10 | 5,345,116 | `0xf3a9e0b7646df44d2a537934d610387ad663442c7f8eadfc0f768c6a1f94a096` | `active=false` verified | [tx](https://explorer-test.qday.info/tx/0xf3a9e0b7646df44d2a537934d610387ad663442c7f8eadfc0f768c6a1f94a096) |
| 13 | Owner withdraws remainder | 2026-12-10 | 5,345,121 | `0x4777db605f9bca0ccea20296a3911713c26fdbea9d1df66cce22cda22bffd337` | withdraw 0.75 tUSD8 | [tx](https://explorer-test.qday.info/tx/0x4777db605f9bca0ccea20296a3911713c26fdbea9d1df66cce22cda22bffd337) |

Free `eth_call` proofs during the demo (no gas spent): agent over-cap payment reverted
`OverPerPayment(600000, 500000)`; owner-as-caller reverted `NotAgent(1, deployer)`;
post-revoke payment reverted `Inactive(1)`.

Balances after tx #13: deployer 4.75 tUSD8 + 0.986252972 tQDAY · agent 0.009857397 tQDAY ·
recipient 0.25 tUSD8 · vault 0. Total demo gas ≈ 0.000664 tQDAY (plus the 0.01 tQDAY agent-gas float).

## 2026-12-10 — ERC-6551 token-bound accounts + HandleMarketplace

Minimal-profile ERC-6551 registry/account deployed (self-contained accounts,
`implementation` reserved = address(0)) plus an escrow marketplace for handles.
`@ada`'s token-bound account: `0x0b3F799749439597248f44e0D44EA2B3fDe3817F`
(deterministic from registry `accountOf(names, idOf("ada"), 0, 0, 44005)`).

| # | Kind | Time (UTC) | Block | Tx | Amount / gas | Explorer |
|---|------|-----------|-------|----|--------------|----------|
| 14 | Deploy `ERC6551Registry` | 2026-12-10 | — | `0xdbe3feb324f1675ddc36e509ac2b41662844fcb6180e15543f41b9c9e116b7ff` | → `0x79C646976db339D46A1B1646c82AE2bb431E56a5` | [tx](https://explorer-test.qday.info/tx/0xdbe3feb324f1675ddc36e509ac2b41662844fcb6180e15543f41b9c9e116b7ff) |
| 15 | Deploy `HandleMarketplace` | 2026-12-10 | — | `0x82ee5846c15b42ea1f5b1a909208c927d260ade0fd58fb9307612997c8b26df7` | → `0x00DA74179B62dd3fd59991C5c2953b1A211d3308` | [tx](https://explorer-test.qday.info/tx/0x82ee5846c15b42ea1f5b1a909208c927d260ade0fd58fb9307612997c8b26df7) |
| 16 | Fund recipient gas | 2026-12-10 | — | `0x51c35ca1c13429f02baae56672c5c1dc7a27b0ac7515a40f720935f3b985df7e` | +0.005 tQDAY to recipient | [tx](https://explorer-test.qday.info/tx/0x51c35ca1c13429f02baae56672c5c1dc7a27b0ac7515a40f720935f3b985df7e) |
| 17 | Create `@ada` token-bound account | 2026-12-10 | — | `0x810ea148f3e403ca3d157c7cb8b272e40df73295c8fc9f740081aff89473b329` | → `0x0b3F799749439597248f44e0D44EA2B3fDe3817F` | [tx](https://explorer-test.qday.info/tx/0x810ea148f3e403ca3d157c7cb8b272e40df73295c8fc9f740081aff89473b329) |
| 18 | Fund `@ada` account | 2026-12-10 | — | `0xd27398536eca558460e3f4571953a718e552edf8be14029aa1e2ac98d4571cf5` | +0.1 tUSD8 to the TBA | [tx](https://explorer-test.qday.info/tx/0xd27398536eca558460e3f4571953a718e552edf8be14029aa1e2ac98d4571cf5) |
| 19 | `@ada` → recipient | 2026-12-10 | — | `0x24f9f8c348f611f929d2ae552f95c09ed895ea8723e21b4190df1a80eb6b2535` | control of TBA moves with NFT | [tx](https://explorer-test.qday.info/tx/0x24f9f8c348f611f929d2ae552f95c09ed895ea8723e21b4190df1a80eb6b2535) |
| 20 | `@ada` → deployer (round-trip 1) | 2026-12-10 | — | `0xcd8adcf94f10501e56ccdc3bdb1ca2a93025ba508ed07ebd08d38859c05ede17` | (spend attempt between reverted off-chain: missing selector in demo script, no tx) | [tx](https://explorer-test.qday.info/tx/0xcd8adcf94f10501e56ccdc3bdb1ca2a93025ba508ed07ebd08d38859c05ede17) |
| 21 | `@ada` → recipient (round-trip 2) | 2026-12-10 | — | `0xce56180d38a797c491cbd34ebb095a613a152d8001eddd41ef74db39655b4a54` | — | [tx](https://explorer-test.qday.info/tx/0xce56180d38a797c491cbd34ebb095a613a152d8001eddd41ef74db39655b4a54) |
| 22 | Recipient spends from TBA (`execute`) | 2026-12-10 | — | `0xb714fca87064ea118bd42bcd197a28d2cee66aeeb6df124331789f61cef666bb` | 0.01 tUSD8 TBA → agent | [tx](https://explorer-test.qday.info/tx/0xb714fca87064ea118bd42bcd197a28d2cee66aeeb6df124331789f61cef666bb) |
| 23 | `@ada` → deployer (round-trip 2) | 2026-12-10 | — | `0x92d9c21106785903bcf8612b94d00ce76cf5783e00c7e47139877656c7de12fa` | owner restored | [tx](https://explorer-test.qday.info/tx/0x92d9c21106785903bcf8612b94d00ce76cf5783e00c7e47139877656c7de12fa) |
| 24 | Claim `@bob` | 2026-12-10 | — | `0xd93f28efaf48c6264a9511524483223f07313c96419d7de2150fdc39f8f284f6` | marketplace demo handle | [tx](https://explorer-test.qday.info/tx/0xd93f28efaf48c6264a9511524483223f07313c96419d7de2150fdc39f8f284f6) |
| 25 | Approve marketplace for `@bob` | 2026-12-10 | — | `0xacf80992293098a6bbbfd9c488e3868e7c822ee82c323d56a8d52d28d20b97de` | — | [tx](https://explorer-test.qday.info/tx/0xacf80992293098a6bbbfd9c488e3868e7c822ee82c323d56a8d52d28d20b97de) |
| 26 | List `@bob` (0.5 tUSD8) | 2026-12-10 | — | `0xed53797a59d99c23ef783f08e9cc991f0baae81b435df037c653da9d36e0151b` | escrowed in marketplace | [tx](https://explorer-test.qday.info/tx/0xed53797a59d99c23ef783f08e9cc991f0baae81b435df037c653da9d36e0151b) |
| 27 | Fund buyer (agent) | 2026-12-10 | — | `0x7a305c9684b490023956305f175f861d4cfe4856b197dd1d81260d2a7ff61d24` | +0.6 tUSD8 to agent | [tx](https://explorer-test.qday.info/tx/0x7a305c9684b490023956305f175f861d4cfe4856b197dd1d81260d2a7ff61d24) |
| 28 | Agent approves marketplace | 2026-12-10 | — | `0x87d0f1e698fc4089f1a324c5acb44099ea9f2d6a39db90b3d8634f83ae7d082c` | approve 0.5 tUSD8 | [tx](https://explorer-test.qday.info/tx/0x87d0f1e698fc4089f1a324c5acb44099ea9f2d6a39db90b3d8634f83ae7d082c) |
| 29 | Agent buys `@bob` (`Sold`) | 2026-12-10 | — | `0xfc7e4374b8fdaf150dc9a821bbc5898fbefffb032f78a2e13e0e8075fa44e5a9` | 0.5 tUSD8 to seller, NFT to agent | [tx](https://explorer-test.qday.info/tx/0xfc7e4374b8fdaf150dc9a821bbc5898fbefffb032f78a2e13e0e8075fa44e5a9) |
| 30 | `@bob` → deployer (returned) | 2026-12-10 | — | `0xfb4646a6389c5e9ed3945d1546f1dcfaf0026db578d47a15158e8b8687e0f1ea` | demo cleanup | [tx](https://explorer-test.qday.info/tx/0xfb4646a6389c5e9ed3945d1546f1dcfaf0026db578d47a15158e8b8687e0f1ea) |

Balances after tx #30: deployer 4.55 tUSD8 + 0.978575447 tQDAY · agent 0.11 tUSD8 ·
recipient 0.25 tUSD8 · `@ada` TBA 0.09 tUSD8 · `@ada` and `@bob` both owned by deployer again.

## 2026-12-10 — Checkout deployment + gasless payment proof

Deployed the kit `Checkout` (merchant = deployer) so the standard + gasless EIP-3009 rail is live on
testnet, then proved a gasless payment end-to-end with `examples/src/pay-gasless.ts`: agent buyer
(`0x065C…D2b`) signed off-chain, deployer relayer submitted — buyer paid 0 gas.

| # | Kind | Time (UTC) | Block | Tx | Amount / gas | Explorer |
|---|------|-----------|-------|----|--------------|----------|
| 31 | Deploy `Checkout` | 2026-12-10 | — | `0x7b56feb40afae7d6460beb61b2ff1762708fdbe3da779df4930435229df4b555` | → `0x117380F467c30E420E710725F5D1906c4A097a0D` | [tx](https://explorer-test.qday.info/tx/0x7b56feb40afae7d6460beb61b2ff1762708fdbe3da779df4930435229df4b555) |
| 32 | Gasless payment (`payWithAuthorization`) | 2026-12-10 | 5,355,278 | `0x6034738adb5509b575b7a9b764b18b8b2ebad5e8a3ba18603a6899cf45667b01` | 0.1 tUSD8 agent → merchant (relayer-paid gas) | [tx](https://explorer-test.qday.info/tx/0x6034738adb5509b575b7a9b764b18b8b2ebad5e8a3ba18603a6899cf45667b01) |

Balances after tx #32 (derived from tx amounts): deployer 4.65 tUSD8 · agent 0.01 tUSD8.
App relay check after restart: `GET /api/relay?chainId=44005` → `{"enabled":true,...}`.

## Template for future rows

| # | Kind | Time (UTC) | Block | Tx | Amount / gas | Explorer |
|---|------|-----------|-------|----|--------------|----------|
| N | e.g. Send tUSD8 / invoice settle / claim | YYYY-MM-DD HH:MM | block | `0x…` | amount + gas | [tx](https://explorer-test.qday.info/tx/0x…) |
