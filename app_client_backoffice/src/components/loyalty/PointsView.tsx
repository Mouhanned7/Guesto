"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";
import { colors, gradients } from "@/lib/theme";
import { price, points as fmtPoints } from "@/lib/format";
import { redeemPoints } from "@/lib/loyalty-actions";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";

const QUICK = [100, 250, 500];

// Fond de page pêche dérivé de la couleur primaire du thème.
const PAGE_BG =
  "linear-gradient(180deg, color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%, color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%, #F6F5F4 30%)";
const BRAND_SHADOW = (a: number) => `color-mix(in srgb, var(--brand, #F4682E) ${a}%, transparent)`;

export default function PointsView({
  balance: initialBalance = 1250,
  isGuest = false,
  logo,
}: {
  balance?: number;
  isGuest?: boolean;
  logo: string;
}) {
  const router = useRouter();
  const [balance, setBalance] = useState(initialBalance);
  const [pts, setPts] = useState(() => Math.min(250, initialBalance));
  const [pending, startTransition] = useTransition();
  const [feedback, setFeedback] = useState<{ ok: boolean; msg: string } | null>(null);

  const clamp = (n: number) => Math.max(0, Math.min(balance, n));
  const receive = pts * 0.01;
  const pct = balance > 0 ? Math.min(100, (pts / balance) * 100) : 0;

  // Invité : pas de solde à afficher → page épurée avec invitation à se connecter.
  if (isGuest) {
    return (
      <div style={{ position: "absolute", inset: 0, background: PAGE_BG }}>
        <StatusBar />
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Mes points</span>
          <Link href="/menu" aria-label="Menu" style={{ width: 40, height: 40, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={logo} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          </Link>
        </div>

        <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", padding: "0 34px", textAlign: "center" }}>
          <div style={{ width: 92, height: 92, borderRadius: "50%", background: gradients.brand, display: "flex", alignItems: "center", justifyContent: "center", boxShadow: `0 14px 30px ${BRAND_SHADOW(34)}` }}>
            <span style={{ fontSize: 44 }}>🎁</span>
          </div>
          <div style={{ font: "800 21px var(--font)", color: colors.ink, marginTop: 22 }}>Aucun point pour l&apos;instant</div>
          <div style={{ font: "400 14px/1.6 var(--font)", color: colors.inkMute, marginTop: 8 }}>
            Connectez-vous avec Google pour cumuler des points à chaque commande et les convertir en réductions.
          </div>
          <Link
            href="/connexion"
            style={{ marginTop: 24, height: 54, padding: "0 34px", borderRadius: 27, background: colors.brand, color: "#fff", font: "700 15px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: `0 10px 24px ${BRAND_SHADOW(35)}` }}
          >
            Se connecter
          </Link>
        </div>
      </div>
    );
  }

  const setAmount = (n: number) => {
    setPts(clamp(n));
    setFeedback(null);
  };

  const handleRedeem = () => {
    if (isGuest) {
      router.push("/connexion");
      return;
    }
    if (pts <= 0 || pending) return;
    setFeedback(null);
    startTransition(async () => {
      const res = await redeemPoints(pts);
      if (res.error) {
        if (typeof res.balance === "number") setBalance(res.balance);
        setFeedback({ ok: false, msg: res.error });
        return;
      }
      const newBalance = res.balance ?? balance - pts;
      setBalance(newBalance);
      setPts(Math.min(pts, newBalance));
      setFeedback({ ok: true, msg: `${fmtPoints(res.redeemed ?? pts)} pts convertis en ${price(res.value ?? receive)}` });
    });
  };

  return (
    <div style={{ position: "absolute", inset: 0, background: PAGE_BG }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", paddingBottom: 104 }}>
        <StatusBar />

        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Mes points</span>
          <Link href="/menu" aria-label="Menu" style={{ width: 40, height: 40, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={logo} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          </Link>
        </div>

        {/* balance card */}
        <div style={{ margin: "18px 24px 0", background: gradients.brand, borderRadius: 24, padding: 22, color: "#fff", boxShadow: `0 12px 28px ${BRAND_SHADOW(32)}`, position: "relative", overflow: "hidden" }}>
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
              <button onClick={() => setAmount(pts - 50)} style={{ width: 46, height: 46, borderRadius: "50%", background: colors.peachB, color: colors.brand, font: "700 26px var(--font)", lineHeight: 0 }} aria-label="Moins">
                −
              </button>
              <div style={{ textAlign: "center" }}>
                <div style={{ font: "800 40px var(--font)", color: colors.ink, lineHeight: 1 }}>{pts}</div>
                <div style={{ font: "500 12px var(--font)", color: colors.inkMute, marginTop: 4 }}>points</div>
              </div>
              <button onClick={() => setAmount(pts + 50)} style={{ width: 46, height: 46, borderRadius: "50%", background: colors.brand, color: "#fff", font: "700 26px var(--font)", lineHeight: 0 }} aria-label="Plus">
                +
              </button>
            </div>

            {/* slider — piste visuelle + input range transparent pour le drag */}
            <div style={{ position: "relative", marginTop: 22, height: 24, display: "flex", alignItems: "center" }}>
              <div style={{ position: "absolute", left: 0, right: 0, height: 7, borderRadius: 5, background: "#F0EDEA" }} />
              <div style={{ position: "absolute", left: 0, height: 7, width: `${pct}%`, borderRadius: 5, background: colors.brand }} />
              <div style={{ position: "absolute", left: `${pct}%`, transform: "translateX(-50%)", width: 24, height: 24, borderRadius: "50%", background: "#fff", boxShadow: "0 2px 8px rgba(0,0,0,.25)", border: `3px solid ${colors.brand}`, pointerEvents: "none" }} />
              <input
                type="range"
                min={0}
                max={Math.max(balance, 0)}
                step={10}
                value={pts}
                onChange={(e) => setAmount(Number(e.target.value))}
                aria-label="Montant à convertir"
                disabled={balance <= 0}
                style={{ position: "absolute", left: 0, right: 0, width: "100%", height: 24, margin: 0, opacity: 0, cursor: balance > 0 ? "pointer" : "default" }}
              />
            </div>
            <div style={{ display: "flex", justifyContent: "space-between", marginTop: 9, font: "400 11px var(--font)", color: "#bbb" }}>
              <span>0</span>
              <span>{fmtPoints(balance)}</span>
            </div>

            <div style={{ marginTop: 18, display: "flex", justifyContent: "space-between", alignItems: "center", background: "color-mix(in srgb, var(--brand, #F4682E) 8%, #fff)", borderRadius: 14, padding: "13px 16px" }}>
              <span style={{ font: "500 13px var(--font)", color: "#666" }}>You&apos;ll receive</span>
              <span style={{ font: "800 19px var(--font)", color: colors.brand }}>{price(receive)}</span>
            </div>
          </div>

          {/* quick amounts */}
          <div style={{ display: "flex", gap: 10, marginTop: 14 }}>
            {QUICK.map((q) => {
              const on = pts === q;
              return (
                <button key={q} onClick={() => setAmount(q)} style={{ flex: 1, height: 42, borderRadius: 14, background: "#fff", boxShadow: on ? `0 0 0 2px ${colors.brand}` : "0 4px 12px rgba(0,0,0,.05)", font: `${on ? 700 : 600} 13px var(--font)`, color: on ? colors.brand : "#444" }}>
                  {q}
                </button>
              );
            })}
            <button onClick={() => setAmount(balance)} style={{ flex: 1, height: 42, borderRadius: 14, background: "#1f1f1f", font: "700 13px var(--font)", color: "#fff" }}>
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
        {feedback && (
          <div
            role="status"
            style={{
              marginBottom: 10,
              borderRadius: 14,
              padding: "10px 14px",
              font: "600 12.5px var(--font)",
              textAlign: "center",
              color: feedback.ok ? "#1F8A5B" : "#C4392B",
              background: feedback.ok ? "rgba(31,138,91,.12)" : "rgba(196,57,43,.10)",
            }}
          >
            {feedback.ok ? "✓ " : ""}
            {feedback.msg}
          </div>
        )}
        <button
          onClick={handleRedeem}
          disabled={!isGuest && (pending || pts <= 0)}
          style={{
            width: "100%",
            height: 58,
            borderRadius: 30,
            background: colors.brand,
            color: "#fff",
            font: "700 16px var(--font)",
            boxShadow: `0 10px 24px ${BRAND_SHADOW(35)}`,
            opacity: !isGuest && (pending || pts <= 0) ? 0.6 : 1,
          }}
        >
          {isGuest ? "Connectez-vous pour convertir" : pending ? "Conversion…" : `Redeem ${pts} pts`}
        </button>
      </div>
    </div>
  );
}
