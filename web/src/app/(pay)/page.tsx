import Link from "next/link";
import { BalanceCard } from "@/components/pay/BalanceCard";
import { InfoIcon } from "@/components/pay/icons";
import { RecentActivity } from "@/components/pay/RecentActivity";

export const metadata = { title: "Home" };

export default function DashboardPage() {
  return (
    <div className="pay-grid">
      <div className="pay-col">
        <BalanceCard />
      </div>

      <div className="pay-col">
        <RecentActivity />
        <div className="pay-note-card">
          <InfoIcon size={18} />
          <p>
            <b>Connect your wallet</b> and the Main balance and Recent list read your real tUSD8 on{" "}
            <b>Aevum Testnet</b>. Without a wallet you are browsing demo data.{" "}
            <Link href="/add" style={{ textDecoration: "underline", textUnderlineOffset: 3, color: "var(--pay-ink)" }}>
              Get test tUSD8
            </Link>
            .
          </p>
        </div>
      </div>
    </div>
  );
}
