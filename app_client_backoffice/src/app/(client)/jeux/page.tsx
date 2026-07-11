import type { ReactNode } from "react";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";

const diceIcon = (
  <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.6">
    <rect x="4" y="4" width="16" height="16" rx="3" />
    <circle cx="9" cy="9" r="1.3" fill="#fff" />
    <circle cx="15" cy="15" r="1.3" fill="#fff" />
    <circle cx="15" cy="9" r="1.3" fill="#fff" />
    <circle cx="9" cy="15" r="1.3" fill="#fff" />
  </svg>
);
const quizIcon = (
  <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.6">
    <circle cx="12" cy="12" r="9" />
    <path d="M9.5 9.5a2.5 2.5 0 014.5 1.5c0 1.6-2 2-2 3.5" />
    <circle cx="12" cy="17.5" r=".8" fill="#fff" />
  </svg>
);
const scratchIcon = (
  <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.6">
    <path d="M3 8l4-4 4 4-4 4z" />
    <path d="M14 4h6v6" />
    <path d="M20 4l-9 9" />
    <path d="M5 14v6h6" />
  </svg>
);
const memoryIcon = (
  <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.6">
    <rect x="3" y="6" width="18" height="12" rx="2" />
    <path d="M7 12h2M8 11v2" />
    <circle cx="16" cy="11" r="1" />
    <circle cx="18" cy="13" r="1" />
  </svg>
);

const GAMES: { name: string; reward: string; grad: string; icon: ReactNode }[] = [
  { name: "Daily Spin", reward: "Win up to 500 pts", grad: "linear-gradient(135deg,#FFE2B0,#FBC02D)", icon: diceIcon },
  { name: "Food Quiz", reward: "Win up to 200 pts", grad: "linear-gradient(135deg,#B9E0C6,#1F8A5B)", icon: quizIcon },
  { name: "Lucky Scratch", reward: "Win up to 150 pts", grad: "linear-gradient(135deg,#FFC9B3,#F4682E)", icon: scratchIcon },
  { name: "Memory Match", reward: "Win up to 300 pts", grad: "linear-gradient(135deg,#B9CCF2,#2A6FDB)", icon: memoryIcon },
];

const CHIPS = ["All", "Spin", "Quiz", "Scratch"];

export default function GamesPage() {
  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", paddingBottom: 30 }}>
        <StatusBar />

        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Play &amp; Win</span>
          <div style={{ display: "flex", alignItems: "center", gap: 5, height: 34, padding: "0 12px", borderRadius: 18, background: "#fff", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
            <Icon name="star" size={14} color={colors.star} />
            <span style={{ font: "700 12px var(--font)", color: colors.ink }}>1,250</span>
          </div>
        </div>

        {/* hero */}
        <div style={{ margin: "18px 24px 0", background: "#1f1733", borderRadius: 24, padding: 20, color: "#fff", position: "relative", overflow: "hidden", boxShadow: "0 12px 28px rgba(31,23,51,.32)" }}>
          <div style={{ position: "absolute", right: -20, top: "50%", transform: "translateY(-50%)", width: 130, height: 130, borderRadius: "50%", background: "conic-gradient(#F4682E 0 60deg,#FBC02D 60deg 120deg,#1F8A5B 120deg 180deg,#2A6FDB 180deg 240deg,#F4682E 240deg 300deg,#FBC02D 300deg 360deg)", boxShadow: "0 0 0 6px rgba(255,255,255,.12)" }} />
          <div style={{ position: "absolute", right: 36, top: "50%", transform: "translateY(-50%)", width: 0, height: 0, borderLeft: "10px solid transparent", borderRight: "10px solid transparent", borderTop: "16px solid #fff" }} />
          <div style={{ position: "relative", maxWidth: 200 }}>
            <div style={{ font: "800 22px var(--font)" }}>Spin the Wheel</div>
            <div style={{ font: "400 12px var(--font)", opacity: 0.82, marginTop: 6 }}>Use 50 pts · Win up to 500 pts every day</div>
            <button style={{ marginTop: 16, height: 40, padding: "0 22px", borderRadius: 22, background: "#fff", color: "#1f1733", font: "700 13px var(--font)" }}>Play now</button>
          </div>
        </div>

        {/* chips */}
        <div style={{ display: "flex", gap: 10, padding: "22px 24px 0", overflow: "hidden" }}>
          {CHIPS.map((c, i) => (
            <div key={c} style={{ height: 38, padding: "0 18px", borderRadius: 20, background: i === 0 ? colors.brand : "#fff", boxShadow: i === 0 ? "none" : "0 4px 12px rgba(0,0,0,.06)", color: i === 0 ? "#fff" : "#444", display: "flex", alignItems: "center", font: "600 13px var(--font)" }}>
              {c}
            </div>
          ))}
        </div>

        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", padding: "22px 24px 0" }}>
          <span style={{ font: "700 17px var(--font)", color: colors.ink }}>Popular Games</span>
          <span style={{ font: "500 13px var(--font)", color: colors.brand }}>View All</span>
        </div>

        {/* grid */}
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 16, padding: "16px 24px 0" }}>
          {GAMES.map((g) => (
            <div key={g.name} style={{ background: "#fff", borderRadius: 20, boxShadow: "0 8px 20px rgba(0,0,0,.07)", overflow: "hidden" }}>
              <div style={{ height: 96, background: g.grad, display: "flex", alignItems: "center", justifyContent: "center" }}>{g.icon}</div>
              <div style={{ padding: "12px 14px" }}>
                <div style={{ font: "600 14px var(--font)", color: colors.ink }}>{g.name}</div>
                <div style={{ font: "600 12px var(--font)", color: colors.brand, marginTop: 4 }}>{g.reward}</div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
