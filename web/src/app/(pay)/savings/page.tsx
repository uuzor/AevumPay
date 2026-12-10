"use client";

import { useState } from "react";
import { ActivityRow } from "@/components/pay/ActivityRow";
import { MoveSheet } from "@/components/pay/MoveSheet";
import { usePay } from "@/lib/pay/store";
import type { AccountKey } from "@/lib/pay/types";

export default function SavingsPage() {
  const { balances, txns, contactById } = usePay();
  const [open, setOpen] = useState(false);
  const [from, setFrom] = useState<AccountKey>("main");

  const moves = txns.filter((txn) => txn.kind === "move-in" || txn.kind === "move-out").slice(0, 4);

  return (
    <>
      <div className="pay-page-title">
        <h1>Savings</h1>
        <p className="pay-sub" style={{ marginTop: 6 }}>
          Set money aside without leaving the app.
        </p>
      </div>

      <section className="pay-card" aria-label="Savings balance">
        <div className="pay-eyebrow">Savings balance</div>
        <div className="pay-amt" style={{ overflow: "visible", height: "auto" }}>
          <span className="num">{balances.savings.toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 })}</span>
          <span className="tick">tUSD8</span>
        </div>
        <p className="pay-sub" style={{ marginTop: 6 }}>
          Instant in and out. No lock-up, and no yield is promised.
        </p>

        <div className="pay-acts">
          <button
            type="button"
            className="pay-btn blue"
            onClick={() => {
              setFrom("main");
              setOpen(true);
            }}
          >
            Move in
          </button>
          <button
            type="button"
            className="pay-btn dark"
            onClick={() => {
              setFrom("savings");
              setOpen(true);
            }}
          >
            Move out
          </button>
        </div>
      </section>

      <section className="pay-card" aria-label="How savings works">
        <div className="pay-details" style={{ marginTop: 0, paddingTop: 0, borderTop: 0 }}>
          <div className="d-row">
            <span>Speed</span>
            <b>Instant</b>
          </div>
          <div className="d-row">
            <span>Fee</span>
            <b>Free</b>
          </div>
          <div className="d-row">
            <span>Held in</span>
            <b>Your wallet (demo)</b>
          </div>
        </div>
      </section>

      <section className="pay-card" aria-label="Savings activity">
        <div className="pay-sec-head">
          <h2>Savings activity</h2>
        </div>
        {moves.length === 0 ? (
          <div className="pay-empty">
            <p>Nothing moved yet.</p>
          </div>
        ) : (
          <div className="pay-list">
            {moves.map((txn) => (
              <ActivityRow key={txn.id} txn={txn} contact={contactById(txn.contactId)} />
            ))}
          </div>
        )}
      </section>

      <div className="pay-note-card">
        <p>
          <b>Not a vault contract yet.</b> In this build, Savings is a second local balance so the flow can be reviewed.
          The on-chain vault is the next step, and until then no yield is promised anywhere in the app.
        </p>
      </div>

      <MoveSheet open={open} onClose={() => setOpen(false)} defaultFrom={from} />
    </>
  );
}
