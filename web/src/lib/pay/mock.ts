import type { Balances, Contact, Txn } from "./types";

export const mockContacts: Contact[] = [
  {
    id: "kabir",
    name: "Kabir Malhotra",
    handle: "@kabir",
    address: "0x71C3a9f4b8d2e6a1c5f0b7d9e3a6c2f8b4d1e7a2",
    hue: 218,
  },
  {
    id: "aisha",
    name: "Aisha Khan",
    handle: "@aisha",
    address: "0x2c8E5d1a7B9f3e6c0D4a8b2F5e1c7d9a3B6f0e41",
    hue: 162,
  },
  {
    id: "coffee",
    name: "Aevum Coffee",
    handle: "@aevumcoffee",
    address: "0x9F2b7C4e1A8d5f0c3E6b9a2D7c4F1e8a5B0d3c62",
    hue: 28,
    kind: "merchant",
  },
  {
    id: "lena",
    name: "Lena Ortiz",
    handle: "@lena",
    address: "0x4B7d1E9a2C5f8b0D3e6A1c4F7b9d2E5a8C0f3b74",
    hue: 282,
  },
];

export const demoAddress = "0x8F4a2C7b1E9d5A3c6B8f0D2e7A4c9B1f5D3e8C60";

export const mockBalances: Balances = {
  main: 1284.5,
  savings: 420,
};

/**
 * Precomputed dates keep the first paint deterministic (no server/client
 * `Date` mismatch). Swap these for real timestamps when the flows are wired.
 */
export const mockTxns: Txn[] = [
  {
    id: "tx-kabir",
    kind: "send",
    contactId: "kabir",
    note: "Concert tickets",
    amount: 86.5,
    when: "Today",
    time: "14:32",
    status: "done",
  },
  {
    id: "tx-aisha",
    kind: "receive",
    contactId: "aisha",
    note: "Dinner split",
    amount: 24,
    when: "Today",
    time: "11:20",
    status: "done",
  },
  {
    id: "tx-faucet",
    kind: "deposit",
    note: "Testnet faucet",
    amount: 100,
    when: "Today",
    time: "09:12",
    status: "done",
  },
  {
    id: "tx-savings-out",
    kind: "move-out",
    note: "Set aside",
    amount: 50,
    when: "Yesterday",
    time: "18:04",
    status: "done",
  },
  {
    id: "tx-coffee",
    kind: "send",
    contactId: "coffee",
    note: "Flat white",
    amount: 12,
    when: "Yesterday",
    time: "08:40",
    status: "pending",
  },
  {
    id: "tx-lena",
    kind: "receive",
    contactId: "lena",
    note: "Rent share",
    amount: 45,
    when: "Dec 7",
    time: "19:15",
    status: "done",
  },
  {
    id: "tx-savings-in",
    kind: "move-in",
    note: "Round-up",
    amount: 120,
    when: "Dec 6",
    time: "10:02",
    status: "done",
  },
];

/** Seven days of net flow, in tUSD8, for the small sparkline. */
export const mockWeekFlow = [18, 44, 12, -26, 8, 31, 37.5];
