"use client";

import { useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Roue de la chance : rotation animée puis crédit réel des points (le montant
 * est décidé côté serveur par la RPC, l'angle est purement décoratif).
 */
export default function SpinWheel({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: () => Promise<ClaimResult>;
}) {
  const [angle, setAngle] = useState(0);
  const [spinning, setSpinning] = useState(false);
  const [result, setResult] = useState<ClaimResult | null>(null);

  const spin = async () => {
    if (spinning) return;
    setSpinning(true);
    // 5 tours + offset aléatoire (visuel).
    const target = angle + 360 * 5 + Math.floor(Math.random() * 360);
    setAngle(target);

    // Lance la réclamation en parallèle de l'animation (~2,6 s).
    const [res] = await Promise.all([
      onWin(),
      new Promise((r) => setTimeout(r, 2600)),
    ]);
    setSpinning(false);
    setResult(res);
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 34, padding: 24 }}>
      {/* pointeur */}
      <div style={{ position: "relative", width: 260, height: 260 }}>
        <div style={{ position: "absolute", left: "50%", top: -6, transform: "translateX(-50%)", width: 0, height: 0, borderLeft: "12px solid transparent", borderRight: "12px solid transparent", borderTop: "20px solid #fff", zIndex: 2, filter: "drop-shadow(0 2px 3px rgba(0,0,0,.4))" }} />
        <div
          style={{
            width: 260,
            height: 260,
            borderRadius: "50%",
            background:
              "conic-gradient(#F4682E 0 60deg,#FBC02D 60deg 120deg,#1F8A5B 120deg 180deg,#2A6FDB 180deg 240deg,#8A4FBE 240deg 300deg,#F8964F 300deg 360deg)",
            boxShadow: "0 0 0 8px rgba(255,255,255,.14), 0 16px 40px rgba(0,0,0,.5)",
            transform: `rotate(${angle}deg)`,
            transition: "transform 2.6s cubic-bezier(.17,.67,.16,1)",
          }}
        />
        <div style={{ position: "absolute", left: "50%", top: "50%", transform: "translate(-50%,-50%)", width: 54, height: 54, borderRadius: "50%", background: "#fff", boxShadow: "0 4px 12px rgba(0,0,0,.3)", display: "flex", alignItems: "center", justifyContent: "center", font: "800 12px var(--font)", color: colors.brand }}>
          SPIN
        </div>
      </div>

      <button
        onClick={spin}
        disabled={spinning}
        style={{ height: 56, padding: "0 44px", borderRadius: 28, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 12px 26px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)", opacity: spinning ? 0.7 : 1 }}
      >
        {spinning ? "La roue tourne…" : alreadyPlayed ? "Retenter (revenez demain)" : "Tourner la roue"}
      </button>

      {result && <GameOutcome result={result} onClose={() => setResult(null)} />}
    </div>
  );
}
