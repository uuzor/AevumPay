"use client";

import { useConnectModal } from "@rainbow-me/rainbowkit";
import Link from "next/link";
import { useAccount, useDisconnect } from "wagmi";
import { Avatar } from "@/components/pay/Avatar";
import { CopyButton } from "@/components/pay/CopyButton";
import { ChevronRight, InfoIcon, LockIcon } from "@/components/pay/icons";
import { usePay } from "@/lib/pay/store";
import { useNetwork } from "@/lib/network";
import { shortAddress } from "@/lib/pay/format";
import { demoAddress } from "@/lib/pay/mock";

const DEMO_ADDRESS = demoAddress;

export default function SettingsPage() {
  const { theme, setTheme, live } = usePay();
  const { net } = useNetwork();
  const { address, isConnected } = useAccount();
  const { disconnect } = useDisconnect();
  const { openConnectModal } = useConnectModal();
  const profileAddress = address ?? DEMO_ADDRESS;

  return (
    <>
      <div className="pay-page-title">
        <h1>Settings</h1>
      </div>

      <section className="pay-card" aria-label="Profile">
        <div className="pay-savings">
          <div style={{ display: "flex", alignItems: "center", gap: 14, minWidth: 0 }}>
            <Avatar name={isConnected ? "Connected wallet" : "Demo wallet"} hue={218} size={52} />
            <div style={{ minWidth: 0 }}>
              <div style={{ fontSize: 17, fontWeight: 600, letterSpacing: "-0.02em" }}>
                {isConnected ? "Connected wallet" : "Demo wallet"}
              </div>
              <div className="pay-addr" style={{ marginTop: 2 }}>
                {shortAddress(profileAddress)}
              </div>
            </div>
          </div>
          <CopyButton value={profileAddress} />
        </div>
        <div className="pay-chip" style={{ marginTop: 16 }}>
          {live ? "Aevum Testnet · tUSD8 · live balance" : "Aevum Testnet · tUSD8 · demo data"}
        </div>
        <div className="pay-acts" style={{ gridTemplateColumns: "1fr" }}>
          {isConnected ? (
            <button type="button" className="pay-btn dark" onClick={() => disconnect()}>
              Disconnect wallet
            </button>
          ) : (
            <button type="button" className="pay-btn blue" onClick={() => openConnectModal?.()}>
              Connect wallet
            </button>
          )}
        </div>
      </section>

      <section className="pay-group" aria-label="Appearance">
        <div className="g-row">
          <span className="k">Appearance</span>
          <div className="pay-theme" role="group" aria-label="Theme">
            <button type="button" aria-pressed={theme === "dark"} onClick={() => setTheme("dark")}>
              Dark
            </button>
            <button type="button" aria-pressed={theme === "light"} onClick={() => setTheme("light")}>
              Light
            </button>
          </div>
        </div>
        <div className="g-row">
          <span className="k">
            Reduce motion
            <small>Honours your system setting too</small>
          </span>
          <span className="v">
            <LockIcon size={14} /> Soon
          </span>
        </div>
      </section>

      <section className="pay-group" aria-label="Network">
        <Link href="/setup" className="g-row">
          <span className="k">
            Network
            <small>
              {net.label} · chain {net.chain.id}
            </small>
          </span>
          <span className="v">
            <ChevronRight size={16} />
          </span>
        </Link>
        <div className="g-row">
          <span className="k">
            Asset
            <small>tUSD8 · 6 decimals · EIP-3009</small>
          </span>
          <span className="v">Test money</span>
        </div>
      </section>

      <section className="pay-group" aria-label="Security">
        <div className="g-row">
          <span className="k">
            Sessions and limits
            <small>Scoped session keys and spending caps</small>
          </span>
          <span className="v">Phase 2</span>
        </div>
        <div className="g-row">
          <span className="k">
            Connected apps and agents
            <small>Review, pause and revoke access</small>
          </span>
          <span className="v">Phase 2</span>
        </div>
      </section>

      <section className="pay-group" aria-label="Developer tools">
        <Link href="/setup" className="g-row">
          <span className="k">Setup checker</span>
          <span className="v">
            <ChevronRight size={16} />
          </span>
        </Link>
        <Link href="/checkout" className="g-row">
          <span className="k">Checkout demo</span>
          <span className="v">
            <ChevronRight size={16} />
          </span>
        </Link>
        <Link href="/setup/activity" className="g-row">
          <span className="k">On-chain event log</span>
          <span className="v">
            <ChevronRight size={16} />
          </span>
        </Link>
        <Link href="/docs" className="g-row">
          <span className="k">Developer docs</span>
          <span className="v">
            <ChevronRight size={16} />
          </span>
        </Link>
      </section>

      <div className="pay-note-card">
        <InfoIcon size={18} />
        <p>
          <b>No custody, no accounts.</b> Aevum Pay never holds your funds and never stores a password. With a wallet
          connected, balances and recent payments are read from Aevum; without one, the app shows demo data.
        </p>
      </div>
    </>
  );
}
