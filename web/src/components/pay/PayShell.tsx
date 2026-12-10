"use client";

import { useConnectModal } from "@rainbow-me/rainbowkit";
import Link from "next/link";
import { usePathname } from "next/navigation";
import type { ReactNode } from "react";
import { useAccount } from "wagmi";
import { shortAddress } from "@/lib/pay/format";
import { useNetwork } from "@/lib/network";
import { usePay } from "@/lib/pay/store";
import { ActivityIcon, HomeIcon, KeyIcon, SavingsIcon, SettingsIcon } from "./icons";

type IconType = (props: { size?: number }) => ReactNode;

const nav: { href: string; label: string; icon: IconType; exact?: boolean }[] = [
  { href: "/", label: "Home", icon: HomeIcon, exact: true },
  { href: "/activity", label: "Activity", icon: ActivityIcon },
  { href: "/agents", label: "Agents", icon: KeyIcon },
  { href: "/savings", label: "Savings", icon: SavingsIcon },
  { href: "/settings", label: "Settings", icon: SettingsIcon },
];

export function PayShell({ children }: { children: ReactNode }) {
  const { theme } = usePay();
  const { net } = useNetwork();
  const pathname = usePathname();
  const { address, isConnected } = useAccount();
  const { openConnectModal } = useConnectModal();

  const active = (href: string, exact?: boolean) =>
    exact ? pathname === href : pathname === href || pathname.startsWith(`${href}/`);

  // Committing a payment is a full-screen moment: no chrome until it is done.
  const focus = pathname.startsWith("/send/review") || pathname.startsWith("/send/done");

  if (focus) {
    return (
      <div className="pay" data-theme={theme}>
        <div className="pay-focus">{children}</div>
      </div>
    );
  }

  return (
    <div className="pay" data-theme={theme}>
      <a className="skip-link" href="#pay-main">
        Skip to content
      </a>

      <div className="pay-shell">
        <aside className="pay-rail">
          <Link href="/" className="pay-brand desktop">
            <span className="pay-brand-mark" aria-hidden="true" />
            <span>Aevum Pay</span>
          </Link>

          <nav className="rail-nav" aria-label="Primary">
            {nav.map(({ href, label, icon: Icon, exact }) => (
              <Link key={href} href={href} aria-current={active(href, exact) ? "page" : undefined}>
                <Icon size={19} />
                {label}
              </Link>
            ))}
            <Link href="/add">
              <span className="pay-ib" aria-hidden="true">
                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round">
                  <path d="M12 5v14M5 12h14" />
                </svg>
              </span>
              Add money
            </Link>
          </nav>

          <div className="rail-foot">
            <span>
              {net.label} · {net.chain.id}
            </span>
            <span>tUSD8 · live when a wallet is connected</span>
            <Link href="/docs" style={{ textDecoration: "underline", textUnderlineOffset: 3 }}>
              Developer docs
            </Link>
          </div>
        </aside>

        <div className="pay-main" id="pay-main">
          <header className="pay-top">
            <Link href="/" className="pay-brand">
              <span className="pay-brand-mark" aria-hidden="true" />
              <span>Aevum Pay</span>
            </Link>
            <div className="pay-top-end">
              <span className="pay-net" title={`${net.label} · chain ${net.chain.id}`}>
                <span className="dot" aria-hidden="true" />
                {net.label}
              </span>
              {isConnected && address ? (
                <Link href="/settings" className="pay-net pay-addr" title={address} aria-label="Wallet settings">
                  {shortAddress(address)}
                </Link>
              ) : (
                <button type="button" className="pay-net" style={{ cursor: "pointer" }} onClick={() => openConnectModal?.()}>
                  Connect
                </button>
              )}
            </div>
          </header>

          <div className="pay-body">{children}</div>
        </div>
      </div>

      <nav className="pay-tabs" aria-label="Primary">
        {nav.map(({ href, label, icon: Icon, exact }) => (
          <Link key={href} href={href} aria-current={active(href, exact) ? "page" : undefined}>
            <Icon size={21} />
            {label}
          </Link>
        ))}
      </nav>
    </div>
  );
}
