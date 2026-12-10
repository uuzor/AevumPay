"use client";

import { useEffect, useMemo, useState } from "react";
import { money } from "@/lib/pay/format";
import { usePay } from "@/lib/pay/store";
import type { AccountKey } from "@/lib/pay/types";
import { CheckIcon, SwapIcon } from "./icons";
import { Sheet } from "./Sheet";
import { SlideToConfirm } from "./SlideToConfirm";

const label: Record<AccountKey, string> = { main: "Main", savings: "Savings" };

export function MoveSheet({
  open,
  onClose,
  defaultFrom = "main",
}: {
  open: boolean;
  onClose: () => void;
  defaultFrom?: AccountKey;
}) {
  const { balances, move, live } = usePay();
  const [from, setFrom] = useState<AccountKey>(defaultFrom);
  const [raw, setRaw] = useState("");
  const [done, setDone] = useState<number | null>(null);

  useEffect(() => {
    if (!open) return;
    setFrom(defaultFrom);
    setRaw("");
    setDone(null);
  }, [open, defaultFrom]);

  const to: AccountKey = from === "main" ? "savings" : "main";
  const available = balances[from];
  const amount = Number.parseFloat(raw.replace(/,/g, ""));
  const valid = Number.isFinite(amount) && amount > 0 && amount <= available;

  const quick = useMemo(() => {
    const values = [25, 50, 100].filter((v) => v < available);
    return [...values, available];
  }, [available]);

  const setAmount = (value: number) => setRaw(String(Number(value.toFixed(2))));

  return (
    <Sheet
      open={open}
      onClose={onClose}
      title={live ? "Savings is demo-only for now" : done === null ? `Move to ${label[to].toLowerCase()}` : "Moved"}
      sub={done === null && !live ? "Instant and free between your two accounts." : undefined}
    >
      {live ? (
        <>
          <p className="pay-sub" style={{ marginBottom: 18 }}>
            With a wallet connected, your Main balance is read live from Aevum. Savings is still a local demo bucket
            — no vault contract yet — so moving money here would not reflect a real transfer. Disconnect the wallet
            in Settings to try the demo move.
          </p>
          <button type="button" className="pay-btn blue wide" onClick={onClose}>
            Done
          </button>
        </>
      ) : done === null ? (
        <>
          <div className="pay-move-acc">
            <div className="pay-acc-line">
              <div>
                <div className="n">From</div>
                <div className="v">{label[from]}</div>
              </div>
              <div className="v num">{money(balances[from])}</div>
            </div>
            <button
              type="button"
              className="pay-swap"
              aria-label={`Swap direction: move from ${label[to]} instead`}
              onClick={() => {
                setFrom(to);
                setRaw("");
              }}
            >
              <SwapIcon size={16} />
            </button>
            <div className="pay-acc-line">
              <div>
                <div className="n">To</div>
                <div className="v">{label[to]}</div>
              </div>
              <div className="v num">{money(balances[to])}</div>
            </div>
          </div>

          <div className="pay-entry" style={{ marginTop: 22 }}>
            <span className="sym">tUSD8</span>
            <input
              inputMode="decimal"
              value={raw}
              onChange={(event) => setRaw(event.target.value.replace(/[^0-9.]/g, ""))}
              placeholder="0.00"
              aria-label={`Amount to move to ${label[to]}`}
            />
          </div>
          <div className={`pay-hint${raw && !valid ? " bad" : ""}`}>
            {raw && !valid ? "That is more than this account holds." : `Available ${money(available)}`}
          </div>

          <div className="pay-quick">
            {quick.map((value, index) => (
              <button key={`${value}-${index}`} type="button" onClick={() => setAmount(value)}>
                {index === quick.length - 1 && value === available ? "Max" : money(value, 0, 0)}
              </button>
            ))}
          </div>

          <SlideToConfirm
            key={`${from}-${raw}`}
            label={`Slide to move to ${label[to]}`}
            releaseLabel="Release to move"
            doneLabel="Moved"
            disabled={!valid}
            onConfirm={() => {
              move(from, to, amount);
              setDone(amount);
            }}
          />
        </>
      ) : (
        <div className="pay-receipt">
          <div className="pay-ring">
            <span className="ok">
              <CheckIcon size={26} />
            </span>
          </div>
          <h1>Moved</h1>
          <div className="big num">{money(done)}</div>
          <p className="meta">
            {label[from]} → {label[to]}
            <br />
            Instant · free
          </p>
          <div className="acts">
            <button type="button" className="pay-btn blue wide" onClick={onClose}>
              Done
            </button>
            <button
              type="button"
              className="pay-btn ghost wide"
              onClick={() => {
                setDone(null);
                setFrom(to);
                setRaw("");
              }}
            >
              Move it back
            </button>
          </div>
        </div>
      )}
    </Sheet>
  );
}
