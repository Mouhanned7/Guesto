"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { colors } from "@/lib/theme";
import { price, points as fmtPoints } from "@/lib/format";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import { ASSET } from "@/data/images";

const QUICK = [100, 250, 500];

export default function PointsView({ balance = 1250 }: { balance?: number }) {
  const router = useRouter();
  const [pts, setPts] = useState(250);

  const clamp = (n: number) => Math.max(0, Math.min(balance, n));
  const receive = pts * 0.01;
  const pct = Math.min(100, (pts / balance) * 100);

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", paddingBottom: 104 }}>
        <StatusBar />

        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>My Points</span>
          <div style={{ width: 40, height: 40, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={ASSET.logo} alt="Canari" style={{ width: 26, height: "auto" }} />
          </div>
        </div>

        {/* balance card */}
        <div style={{ margin: "18px 24px 0", background: "linear-gradient(120deg,#F4682E 0%,#FF9054 100%)", borderRadius: 24, padding: 22, color: "#fff", boxShadow: "0 12px 28px rgba(244,104,46,.32)", position: "relative", overflow: "hidden" }}>
          <div style={{ position: "absolute", right: -30, top: -30, width: 140, height: 140, borderRadius: "50%", background: "rgba(255,255,255,.10)" }} />
          <div style={{ font: "500 13px var(--font)", opacity: 0.92, position: "relative" }}>Total balance</div>
          <div style={{ font: "800 40px var(--font)", marginTop: 4, lineHeight: 1, position: "relative" }}>
            {fmtPoints(balance)} <span style={{ font: "600 15px var(--font)", opacity: 0.9 }}>pts</span>
          </div>
          <div style={{ font: "400 12px var(--font)", opacity: 0.9, marginTop: 6, position: "relative" }}>≈ {price(balance * 0.01)} redeemable value</div>
        </div>

        <div style={{ padding: "24px 24px 0" }}>
          <div style={{ font: "700 16px var(--font)", color: colors.ink }}>Redeem points</div>
          <div style={{ font: "400 12px var(--font)", color: colors.inkMute, margin: "4px 0 16px" }}>Set the exact amount to convert</div>

          {/* converter */}
          <div style={{ background: "#fff", borderRadius: 22, boxShadow: "0 8px 20px rgba(0,0,0,.06)", padding: "22px 20px" }}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
              <button onClick={() => setPts((p) => clamp(p - 50))} style={{ width: 46, height: 46, borderRadius: "50%", background: colors.peachB, color: colors.brand, font: "700 26px var(--font)", lineHeight: 0 }} aria-label="Moins">
                −
              </button>
              <div style={{ textAlign: "center" }}>
                <div style={{ font: "800 40px var(--font)", color: colors.ink, lineHeight: 1 }}>{pts}</div>
                <div style={{ font: "500 12px var(--font)", color: colors.inkMute, marginTop: 4 }}>points</div>
              </div>
              <button onClick={() => setPts((p) => clamp(p + 50))} style={{ width: 46, height: 46, borderRadius: "50%", background: colors.brand, color: "#fff", font: "700 26px var(--font)", lineHeight: 0 }} aria-label="Plus">
                +
              </button>
            </div>

            {/* slider */}
            <div style={{ marginTop: 22, height: 7, borderRadius: 5, background: "#F0EDEA", position: "relative" }}>
              <div style={{ position: "absolute", left: 0, top: 0, height: "100%", width: `${pct}%`, borderRadius: 5, background: colors.brand }} />
              <div style={{ position: "absolute", left: `${pct}%`, top: "50%", transform: "translate(-50%,-50%)", width: 24, height: 24, borderRadius: "50%", background: "#fff", boxShadow: "0 2px 8px rgba(0,0,0,.25)", border: `3px solid ${colors.brand}` }} />
            </div>
            <div style={{ display: "flex", justifyContent: "space-between", marginTop: 9, font: "400 11px var(--font)", color: "#bbb" }}>
              <span>0</span>
              <span>{fmtPoints(balance)}</span>
            </div>

            <div style={{ marginTop: 18, display: "flex", justifyContent: "space-between", alignItems: "center", background: "#FFF6F2", borderRadius: 14, padding: "13px 16px" }}>
              <span style={{ font: "500 13px var(--font)", color: "#666" }}>You&apos;ll receive</span>
              <span style={{ font: "800 19px var(--font)", color: colors.brand }}>{price(receive)}</span>
            </div>
          </div>

          {/* quick amounts */}
          <div style={{ display: "flex", gap: 10, marginTop: 14 }}>
            {QUICK.map((q) => {
              const on = pts === q;
              return (
                <button key={q} onClick={() => setPts(q)} style={{ flex: 1, height: 42, borderRadius: 14, background: "#fff", boxShadow: on ? `0 0 0 2px ${colors.brand}` : "0 4px 12px rgba(0,0,0,.05)", font: `${on ? 700 : 600} 13px var(--font)`, color: on ? colors.brand : "#444" }}>
                  {q}
                </button>
              );
            })}
            <button onClick={() => setPts(balance)} style={{ flex: 1, height: 42, borderRadius: 14, background: "#1f1f1f", font: "700 13px var(--font)", color: "#fff" }}>
              Max
            </button>
          </div>

          {/* play to win */}
          <button onClick={() => router.push("/jeux")} style={{ width: "100%", textAlign: "left", marginTop: 18, display: "flex", alignItems: "center", gap: 14, background: "#1f1733", borderRadius: 20, padding: 16, color: "#fff", boxShadow: "0 10px 24px rgba(31,23,51,.30)" }}>
            <div style={{ width: 52, height: 52, borderRadius: "50%", flex: "none", background: "conic-gradient(#F4682E 0 60deg,#FBC02D 60deg 120deg,#1F8A5B 120deg 180deg,#2A6FDB 180deg 240deg,#F4682E 240deg 300deg,#FBC02D 300deg 360deg)" }} />
            <div style={{ flex: 1 }}>
              <div style={{ font: "700 14px var(--font)" }}>Or play to win more</div>
              <div style={{ font: "400 12px var(--font)", opacity: 0.8, marginTop: 2 }}>Spend points on games &amp; win big</div>
            </div>
            <Icon name="chevronRight" size={20} color="#fff" strokeWidth={2} />
          </button>
        </div>
      </div>

      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 30px" }}>
        <button style={{ width: "100%", height: 58, borderRadius: 30, background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px rgba(244,104,46,.35)" }}>
          Redeem {pts} pts
        </button>
      </div>
    </div>
  );
}
