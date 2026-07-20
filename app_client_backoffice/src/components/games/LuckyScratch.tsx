"use client";

import { useState, useRef } from "react";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Carte à gratter : une grille de tuiles couvre le lot. Le doigt (pointer)
 * fait disparaître les tuiles ; à 60 % dévoilé, le gain réel est réclamé.
 */

const COLS = 6;
const ROWS = 5;
const TOTAL = COLS * ROWS;
const REVEAL_THRESHOLD = 0.6;

export default function LuckyScratch({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: () => Promise<ClaimResult>;
}) {
  const [cleared, setCleared] = useState<Set<number>>(new Set());
  const [result, setResult] = useState<ClaimResult | null>(null);
  const claimedRef = useRef(false);

  const clearTile = (i: number) => {
    if (claimedRef.current) return;
    setCleared((prev) => {
      if (prev.has(i)) return prev;
      const next = new Set(prev);
      next.add(i);
      if (next.size / TOTAL >= REVEAL_THRESHOLD && !claimedRef.current) {
        claimedRef.current = true;
        onWin().then(setResult);
      }
      return next;
    });
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 22, padding: 24 }}>
      <div style={{ textAlign: "center", font: "500 13px var(--font)", color: "rgba(255,255,255,.7)" }}>
        Grattez la carte avec votre doigt
      </div>

      <div
        onPointerDown={(e) => {
          const el = document.elementFromPoint(e.clientX, e.clientY) as HTMLElement | null;
          if (el?.dataset.tile) clearTile(Number(el.dataset.tile));
        }}
        onPointerMove={(e) => {
          if (e.buttons !== 1 && e.pointerType === "mouse") return;
          const el = document.elementFromPoint(e.clientX, e.clientY) as HTMLElement | null;
          if (el?.dataset.tile) clearTile(Number(el.dataset.tile));
        }}
        style={{ position: "relative", width: 280, height: 200, borderRadius: 20, overflow: "hidden", boxShadow: "0 16px 40px rgba(0,0,0,.5)", touchAction: "none" }}
      >
        {/* lot dessous */}
        <div style={{ position: "absolute", inset: 0, background: "linear-gradient(135deg, color-mix(in srgb, var(--brand, #F4682E) 32%, #FFFFFF), var(--brand, #F4682E))", display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", color: "#fff" }}>
          <div style={{ fontSize: 40 }}>🎁</div>
          <div style={{ font: "800 20px var(--font)", marginTop: 6 }}>Votre lot !</div>
        </div>

        {/* tuiles à gratter */}
        <div style={{ position: "absolute", inset: 0, display: "grid", gridTemplateColumns: `repeat(${COLS},1fr)`, gridTemplateRows: `repeat(${ROWS},1fr)` }}>
          {Array.from({ length: TOTAL }, (_, i) => (
            <div
              key={i}
              data-tile={i}
              style={{
                background: "linear-gradient(135deg,#b9b3bf,#8a8291)",
                borderRight: "1px solid rgba(255,255,255,.08)",
                borderBottom: "1px solid rgba(255,255,255,.08)",
                opacity: cleared.has(i) ? 0 : 1,
                transition: "opacity .15s",
                pointerEvents: cleared.has(i) ? "none" : "auto",
              }}
            />
          ))}
        </div>
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà gratté aujourd&apos;hui — revenez demain pour un nouveau lot.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} />}
    </div>
  );
}
