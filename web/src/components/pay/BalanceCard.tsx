"use client";

import Link from "next/link";
import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { money, signedMoney } from "@/lib/pay/format";
import { mockWeekFlow } from "@/lib/pay/mock";
import { usePay } from "@/lib/pay/store";
import type { AccountKey } from "@/lib/pay/types";
import { ArrowUpRight, CheckIcon, ChevronDown, ReceiveIcon, TrendIcon, WalletIcon } from "./icons";
import { MoveSheet } from "./MoveSheet";
import { Sparkline } from "./Sparkline";

const label: Record<AccountKey, string> = { main: "Main", savings: "Savings" };

const flows: Record<string, { values: number[]; caption: string }> = {
  "1D": { values: [0, -8, -12, 6, 14, 9, 4], caption: "Today" },
  "1W": { values: mockWeekFlow, caption: "This week" },
  "1M": { values: [12, -8, 22, 9, -14, 6, 18, 24, -6, 11, 16, 8], caption: "This month" },
  All: { values: [6, 12, 4, 18, 26, 14, 22, 8, 30, 24, 12, 36, 28, 40, 34, 46], caption: "All time" },
};

const ranges = Object.keys(flows);

function Odometer({ text }: { text: string }) {
  return (
    <span className="digits" aria-hidden="true">
      {Array.from(text).map((char, index) => (
        <span className="pay-digit" key={`${index}-${char}`}>
          {char}
        </span>
      ))}
    </span>
  );
}

export function BalanceCard() {
  const { active, setActive, balances, activeBalance, netToday } = usePay();
  const [open, setOpen] = useState(false);
  const [moving, setMoving] = useState(false);
  const [view, setView] = useState<"account" | "flow">("account");
  const [range, setRange] = useState("1W");
  const [animating, setAnimating] = useState(false);
  const [viewHeight, setViewHeight] = useState<number>();
  const wrapRef = useRef<HTMLDivElement>(null);
  const viewRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    const close = (event: MouseEvent) => {
      if (!wrapRef.current?.contains(event.target as Node)) setOpen(false);
    };
    const onKey = (event: KeyboardEvent) => event.key === "Escape" && setOpen(false);
    document.addEventListener("mousedown", close);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", close);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  // Measure the face that is showing on every frame it changes size, so the card
  // can morph between the balance and the net flow instead of jumping.
  useLayoutEffect(() => {
    const el = viewRef.current;
    if (!el) return;
    const measure = () => setViewHeight(el.getBoundingClientRect().height);
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(el);
    return () => observer.disconnect();
  }, [view, range]);

  // Clip only while the height is moving; the account menu must not be cut off.
  useEffect(() => {
    setAnimating(true);
    const id = window.setTimeout(() => setAnimating(false), 480);
    return () => window.clearTimeout(id);
  }, [view]);

  const onFlow = view === "flow";
  const empty = activeBalance === 0;
  const flow = flows[range];
  const flowTotal = flow.values.reduce((sum, value) => sum + value, 0);

  return (
    <section className="pay-card" aria-label={onFlow ? "Net flow" : `${label[active]} balance`}>
      <div className="pay-bal-top">
        <div className="pay-bal-label">{onFlow ? "Net flow" : active === "main" ? "Available" : "Set aside"}</div>

        <div className="pay-bal-right">
          <Link href="/add" className="pay-ib" aria-label="Receive tUSD8">
            <ReceiveIcon size={17} />
          </Link>

          <button
            type="button"
            className="pay-ib"
            aria-label={onFlow ? "Show balance" : "Show net flow"}
            onClick={() => setView(onFlow ? "account" : "flow")}
          >
            {onFlow ? <WalletIcon size={17} /> : <TrendIcon size={17} />}
          </button>

          <div ref={wrapRef} className={`pay-pill-wrap${open ? " open" : ""}`}>
            <button
              type="button"
              className="pay-pill"
              aria-haspopup="menu"
              aria-expanded={open}
              onClick={() => setOpen((value) => !value)}
            >
              {label[active]}
              <ChevronDown size={16} />
            </button>
            <div className="pay-menu" role="menu" aria-label="Accounts">
              {(["main", "savings"] as const).map((key) => (
                <button
                  key={key}
                  type="button"
                  role="menuitemradio"
                  aria-checked={active === key}
                  onClick={() => {
                    setActive(key);
                    setOpen(false);
                  }}
                >
                  <span className="m-name">{label[key]}</span>
                  <span className="m-bal">{money(balances[key])}</span>
                  {active === key && (
                    <span className="m-check">
                      <CheckIcon size={15} />
                    </span>
                  )}
                </button>
              ))}
            </div>
          </div>
        </div>
      </div>

      <div className={`pay-views${animating ? " anim" : ""}`} style={{ height: viewHeight }}>
        <div className="pay-view" key={view} ref={viewRef}>
          {onFlow ? (
            <>
              <div className="pay-amt">
                <Odometer text={signedMoney(flowTotal)} />
                <span className="tick">tUSD8</span>
                <span className="pay-sr">
                  {signedMoney(flowTotal)} tUSD8 net flow, {flow.caption.toLowerCase()}
                </span>
              </div>

              <div className="pay-flow-row">
                <div className="pay-ranges" role="group" aria-label="Range">
                  {ranges.map((key) => (
                    <button key={key} type="button" aria-pressed={range === key} onClick={() => setRange(key)}>
                      {key}
                    </button>
                  ))}
                </div>
                <span className="pay-flow-cap">{flow.caption}</span>
              </div>

              <Sparkline key={range} values={flow.values} height={54} />

              <p className="pay-flow-note">Money in minus money out. tUSD8 is stable, so this is cash flow, not price.</p>
            </>
          ) : (
            <>
              <div className="pay-amt">
                <Odometer text={money(activeBalance)} />
                <span className="tick">tUSD8</span>
                <span className="pay-sr">
                  {money(activeBalance)} tUSD8, {label[active]}
                </span>
              </div>

              {active === "main" ? (
                <div className={`pay-chip${netToday < 0 ? " dn" : ""}`}>
                  <b>
                    <ArrowUpRight size={13} />
                    {signedMoney(netToday)}
                  </b>
                  today
                </div>
              ) : (
                <div className="pay-chip">Set aside · instant</div>
              )}
            </>
          )}
        </div>
      </div>

      <div className="pay-acts">
        {empty && active === "main" ? (
          <Link href="/add" className="pay-btn blue" style={{ gridColumn: "1 / -1" }}>
            Get test tUSD8
          </Link>
        ) : empty ? (
          <button type="button" className="pay-btn blue" style={{ gridColumn: "1 / -1" }} onClick={() => setMoving(true)}>
            Move from Main
          </button>
        ) : (
          <>
            <Link href="/send" className="pay-btn blue">
              Send
            </Link>
            <button type="button" className="pay-btn dark" onClick={() => setMoving(true)}>
              Move
            </button>
          </>
        )}
      </div>

      <MoveSheet open={moving} onClose={() => setMoving(false)} defaultFrom={active === "main" ? "main" : "savings"} />
    </section>
  );
}
