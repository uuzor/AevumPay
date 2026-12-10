export type AccountKey = "main" | "savings";

export type TxKind = "send" | "receive" | "deposit" | "move-in" | "move-out";

export type TxStatus = "done" | "pending";

export type PartyKind = "person" | "merchant" | "agent";

export interface Contact {
  id: string;
  name: string;
  address: string;
  handle?: string;
  /** Used for the deterministic avatar gradient. */
  hue: number;
  kind?: PartyKind;
}

export interface Txn {
  id: string;
  kind: TxKind;
  /** Set for person/merchant transfers; unset for deposits and account moves. */
  contactId?: string;
  note?: string;
  /** Always positive. Direction comes from `kind`. */
  amount: number;
  /** Display bucket, precomputed so the mock is hydration-safe. */
  when: string;
  time: string;
  status: TxStatus;
  /** Set when the row came from (or settled on) a real chain. */
  hash?: string;
}

export interface Balances {
  main: number;
  savings: number;
}

export interface PayState {
  active: AccountKey;
  setActive: (account: AccountKey) => void;
  balances: Balances;
  contacts: Contact[];
  txns: Txn[];
  contactById: (id?: string) => Contact | undefined;
  netToday: number;
  weekFlow: number;
  activeBalance: number;
}
