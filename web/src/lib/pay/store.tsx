"use client";

import { useQueryClient } from "@tanstack/react-query";
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from "react";
import { parseUnits } from "viem";
import { useAccount, usePublicClient, useWriteContract } from "wagmi";
import { erc20Abi, TUSD8_ADDRESS } from "@aevum-kit/aevum";
import { useNetwork } from "@/lib/network";
import { useLiveWallet } from "./live";
import { mockBalances, mockContacts, mockTxns } from "./mock";
import { shortAddress, txnAmount } from "./format";
import type { AccountKey, Balances, Contact, Txn } from "./types";

type Theme = "dark" | "light";

interface SendArgs {
  contactId: string;
  /** The address value actually transferred to. */
  address: string;
  amount: number;
  note?: string;
}

interface SendResult {
  /** Local receipt id. */
  id: string;
  /** Set when the payment went out on chain. */
  hash?: string;
}

interface PayContextValue {
  active: AccountKey;
  setActive: (account: AccountKey) => void;
  balances: Balances;
  contacts: Contact[];
  txns: Txn[];
  contactById: (id?: string) => Contact | undefined;
  /** Adds a first-time recipient and returns its id. */
  addContact: (address: string, handle?: string) => string;
  netToday: number;
  activeBalance: number;
  theme: Theme;
  setTheme: (theme: Theme) => void;
  /** True when balances and activity come from the connected wallet, not the demo. */
  live: boolean;
  /** The live transfer scan is still running; activity is not settled yet. */
  liveLoading: boolean;
  /** The live transfer scan failed; activity rows should not be trusted as empty. */
  liveError: boolean;
  /** Re-runs the live transfer scan (activity error state). */
  retryActivity: () => void;
  /** Mock settlement: moves value between the two local accounts. */
  move: (from: AccountKey, to: AccountKey, amount: number) => void;
  /** Sends tUSD8 on chain when a wallet is connected, otherwise records a local demo payment. */
  send: (args: SendArgs) => Promise<SendResult>;
}

const PayContext = createContext<PayContextValue | null>(null);

const nowLabel = () =>
  new Date().toLocaleTimeString("en-US", { hour: "2-digit", minute: "2-digit", hour12: false });

const startOfDay = (date: Date) => new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();

/** `Today` / `Yesterday` / `Dec 7`, computed from a block timestamp. */
function dayBucket(seconds: number) {
  const date = new Date(seconds * 1000);
  const days = Math.round((startOfDay(new Date()) - startOfDay(date)) / 86_400_000);
  if (days <= 0) return "Today";
  if (days === 1) return "Yesterday";
  return date.toLocaleDateString("en-US", { month: "short", day: "numeric" });
}

const clock = (seconds: number) =>
  new Date(seconds * 1000).toLocaleTimeString("en-US", { hour: "2-digit", minute: "2-digit", hour12: false });

export function PayProvider({ children }: { children: ReactNode }) {
  const { net } = useNetwork();
  const appChain = net.chain;
  const token = net.key === "local" ? undefined : TUSD8_ADDRESS;
  const { address: wallet, chainId, isConnected } = useAccount();
  const client = usePublicClient({ chainId: appChain.id });
  const { writeContractAsync } = useWriteContract();
  const queryClient = useQueryClient();
  const walletLive = useLiveWallet();

  const [active, setActive] = useState<AccountKey>("main");
  const [localBalances, setLocalBalances] = useState<Balances>(mockBalances);
  const [contacts, setContacts] = useState<Contact[]>(mockContacts);
  const [localTxns, setLocalTxns] = useState<Txn[]>(mockTxns);
  const [theme, setThemeState] = useState<Theme>("dark");

  useEffect(() => {
    const stored = window.localStorage.getItem("aevum-pay-theme");
    if (stored === "light" || stored === "dark") setThemeState(stored);
  }, []);

  const setTheme = useCallback((next: Theme) => {
    setThemeState(next);
    window.localStorage.setItem("aevum-pay-theme", next);
  }, []);

  // A real on-chain balance replaces the demo number, but only once it has loaded.
  const balances = useMemo<Balances>(
    () =>
      walletLive.active && walletLive.balance !== undefined
        ? { main: walletLive.balance, savings: localBalances.savings }
        : localBalances,
    [walletLive.active, walletLive.balance, localBalances],
  );

  /** Recipients met on chain: enough to draw an avatar and a name. */
  const peers = useMemo<Contact[]>(() => {
    if (!walletLive.active) return [];
    const known = new Set(contacts.map((contact) => contact.address.toLowerCase()));
    const out: Contact[] = [];
    for (const transfer of walletLive.transfers) {
      const lower = transfer.peer.toLowerCase();
      if (known.has(lower)) continue;
      known.add(lower);
      out.push({
        id: `addr-${lower}`,
        name: shortAddress(transfer.peer),
        address: transfer.peer,
        hue: Number.parseInt(transfer.peer.slice(2, 6), 16) % 360,
      });
    }
    return out;
  }, [walletLive.active, walletLive.transfers, contacts]);

  const allContacts = useMemo(() => [...contacts, ...peers], [contacts, peers]);

  const contactById = useCallback((id?: string) => allContacts.find((c) => c.id === id), [allContacts]);

  // Chain rows win over the demo list once the scan has succeeded; a saved
  // contact is reused when its address matches. While loading or failed the
  // list stays empty and the UI says so, instead of flashing fake demo rows
  // or a false "no payments".
  const txns = useMemo<Txn[]>(() => {
    if (!walletLive.active) return localTxns;
    if (!walletLive.ready) return [];
    return walletLive.transfers.map((transfer) => {
      const lower = transfer.peer.toLowerCase();
      const saved = contacts.find((contact) => contact.address.toLowerCase() === lower);
      return {
        id: transfer.id,
        kind: transfer.direction === "in" ? "receive" : "send",
        contactId: saved?.id ?? `addr-${lower}`,
        amount: transfer.amount,
        when: dayBucket(transfer.timestamp),
        time: clock(transfer.timestamp),
        status: "done" as const,
        hash: transfer.hash,
      };
    });
  }, [walletLive.active, walletLive.ready, walletLive.transfers, localTxns, contacts]);

  const addContact = useCallback((address: string, handle?: string) => {
    const id = `addr-${address.toLowerCase()}`;
    const cleanHandle = handle ? `@${handle.replace(/^@+/, "").toLowerCase()}` : undefined;
    setContacts((list) =>
      list.some((contact) => contact.id === id)
        ? list.map((contact) =>
            contact.id === id && cleanHandle && !contact.handle ? { ...contact, handle: cleanHandle } : contact,
          )
        : [
            ...list,
            {
              id,
              name: cleanHandle ?? shortAddress(address),
              address: address as Contact["address"],
              handle: cleanHandle,
              hue: Number.parseInt(address.slice(2, 6), 16) % 360,
            },
          ],
    );
    return id;
  }, []);

  const move = useCallback(
    (from: AccountKey, to: AccountKey, amount: number) => {
      if (walletLive.active) return;
      if (!(amount > 0) || from === to || localBalances[from] < amount) return;
      setLocalBalances((b) => ({ ...b, [from]: b[from] - amount, [to]: b[to] + amount }));
      setLocalTxns((list) => [
        {
          id: `mv-${crypto.randomUUID()}`,
          kind: from === "main" ? "move-out" : "move-in",
          note: from === "main" ? "Set aside" : "Moved back",
          amount,
          when: "Today",
          time: nowLabel(),
          status: "done",
        },
        ...list,
      ]);
    },
    [localBalances, walletLive.active],
  );

  const send = useCallback(
    async ({ contactId, address, amount, note }: SendArgs): Promise<SendResult> => {
      const id = `tx-${crypto.randomUUID()}`;

      if (isConnected && chainId !== appChain.id) {
        throw new Error(`Switch your wallet to ${net.label} before sending.`);
      }

      // The real path: a plain ERC-20 transfer, then wait for inclusion so the
      // receipt can link to a transaction the user can verify.
      if (walletLive.active && wallet && token && client) {
        const hash = await writeContractAsync({
          address: token,
          abi: erc20Abi,
          functionName: "transfer",
          args: [address as `0x${string}`, parseUnits(amount.toFixed(2), 6)],
          chainId: appChain.id,
        });
        await client.waitForTransactionReceipt({ hash });
        void queryClient.invalidateQueries({ queryKey: ["pay-transfers"] });
        return { id, hash };
      }

      // Offline demo: keep the flow walkable without a wallet.
      setLocalBalances((b) => ({ ...b, main: Math.max(0, b.main - amount) }));
      setLocalTxns((list) => [
        {
          id,
          kind: "send",
          contactId,
          note: note?.trim() || undefined,
          amount,
          when: "Today",
          time: nowLabel(),
          status: "done",
        },
        ...list,
      ]);
      return { id };
    },
    [appChain.id, chainId, client, isConnected, net.label, queryClient, token, wallet, walletLive.active, writeContractAsync],
  );

  const netToday = useMemo(
    () => txns.filter((t) => t.when === "Today" && t.status === "done").reduce((sum, t) => sum + txnAmount(t), 0),
    [txns],
  );

  const value = useMemo<PayContextValue>(
    () => ({
      active,
      setActive,
      balances,
      contacts: allContacts,
      txns,
      contactById,
      addContact,
      netToday,
      activeBalance: balances[active],
      theme,
      setTheme,
      live: walletLive.active,
      liveLoading: walletLive.active && walletLive.isLoading,
      liveError: walletLive.failed,
      retryActivity: walletLive.refetchTransfers,
      move,
      send,
    }),
    [
      active,
      balances,
      allContacts,
      txns,
      contactById,
      addContact,
      netToday,
      theme,
      setTheme,
      walletLive.active,
      walletLive.isLoading,
      walletLive.failed,
      walletLive.refetchTransfers,
      move,
      send,
    ],
  );

  return <PayContext.Provider value={value}>{children}</PayContext.Provider>;
}

export function usePay() {
  const ctx = useContext(PayContext);
  if (!ctx) throw new Error("usePay must be used inside <PayProvider>");
  return ctx;
}
