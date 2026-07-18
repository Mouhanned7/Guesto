"use client";

import { useEffect, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Séquence du chef (Simon) : une suite d'ingrédients clignote et s'allonge à
 * chaque tour ; reproduisez-la de mémoire. Le score = la plus longue séquence
 * réussie (jusqu'à 15 → 450 pts).
 */

const TILES = [
  { emoji: "🍅", color: "#F4682E" },
  { emoji: "🧀", color: "#FBC02D" },
  { emoji: "🌶️", color: "#1F8A5B" },
  { emoji: "🥖", color: "#2A6FDB" },
];
const MAX = 15;

type Phase = "watch" | "input" | "pause" | "over";

export default function SimonChef({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [seq, setSeq] = useState<number[]>([]);
  const [phase, setPhase] = useState<Phase>("pause");
  const [active, setActive] = useState<number | null>(null);
  const [inputPos, setInputPos] = useState(0);
  const [best, setBest] = useState(0);
  const [result, setResult] = useState<ClaimResult | null>(null);

  const phaseRef = useRef<Phase>(phase);
  phaseRef.current = phase;
  const timers = useRef<ReturnType<typeof setTimeout>[]>([]);
  const clearTimers = () => { timers.current.forEach(clearTimeout); timers.current = []; };

  const rnd = () => Math.floor(Math.random() * TILES.length);

  // Démarrage.
  useEffect(() => {
    const t = setTimeout(() => { setSeq([rnd()]); setPhase("watch"); }, 500);
    return () => { clearTimeout(t); clearTimers(); };
  }, []);

  // Rejoue la séquence dès qu'elle change (phase = watch).
  useEffect(() => {
    if (phaseRef.current !== "watch" || seq.length === 0) return;
    clearTimers();
    seq.forEach((tile, i) => {
      timers.current.push(setTimeout(() => setActive(tile), i * 720 + 350));
      timers.current.push(setTimeout(() => setActive(null), i * 720 + 350 + 420));
    });
    timers.current.push(
      setTimeout(() => { setPhase("input"); setInputPos(0); }, seq.length * 720 + 450),
    );
  }, [seq]);

  const flash = (idx: number) => {
    setActive(idx);
    timers.current.push(setTimeout(() => setActive(null), 180));
  };

  const tap = (idx: number) => {
    if (phaseRef.current !== "input") return;

    if (idx !== seq[inputPos]) {
      clearTimers();
      setPhase("over");
      onWin(best).then(setResult);
      return;
    }

    flash(idx);
    const np = inputPos + 1;
    if (np < seq.length) {
      setInputPos(np);
      return;
    }

    // Tour réussi.
    const reached = seq.length;
    setBest(reached);
    if (reached >= MAX) {
      setPhase("over");
      onWin(reached).then(setResult);
      return;
    }
    setPhase("pause");
    timers.current.push(
      setTimeout(() => { setSeq((s) => [...s, rnd()]); setPhase("watch"); }, 700),
    );
  };

  const hint =
    phase === "watch" ? "Observez…" : phase === "input" ? "À vous de rejouer" : phase === "pause" ? "Bien joué !" : "";

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 22, padding: 24 }}>
      <div style={{ textAlign: "center" }}>
        <div style={{ font: "700 15px var(--font)", color: "#fff" }}>Tour {seq.length} · Record {best}</div>
        <div style={{ font: "500 12px var(--font)", color: "rgba(255,255,255,.6)", marginTop: 4, minHeight: 16 }}>{hint}</div>
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "repeat(2, 96px)", gap: 14 }}>
        {TILES.map((t, i) => {
          const on = active === i;
          return (
            <button
              key={i}
              onClick={() => tap(i)}
              disabled={phase !== "input"}
              style={{
                width: 96,
                height: 96,
                borderRadius: 20,
                border: "none",
                fontSize: 40,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                background: t.color,
                opacity: on ? 1 : 0.42,
                transform: on ? "scale(1.06)" : "scale(1)",
                boxShadow: on ? `0 0 0 4px #fff, 0 10px 24px ${t.color}88` : "0 8px 18px rgba(0,0,0,.35)",
                transition: "opacity .12s, transform .12s, box-shadow .12s",
                cursor: phase === "input" ? "pointer" : "default",
              }}
            >
              {t.emoji}
            </button>
          );
        })}
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`Séquence de ${best}`} />}
    </div>
  );
}
