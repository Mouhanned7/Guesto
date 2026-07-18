"use client";

import { useMemo, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Compte les ingrédients : 6 manches. On affiche un tas d'emojis, l'enfant
 * compte et choisit le bon nombre. Difficulté croissante (plus d'objets).
 * Le score = nombre de bonnes réponses (0..6 → jusqu'à 180 pts, plafonné serveur).
 */

const FOODS = ["🍎", "🍌", "🍓", "🥕", "🍅", "🍒", "🥐", "🍪", "🧀", "🥚"];
const ROUNDS = 6;

type Round = { emoji: string; count: number; options: number[] };

function buildRound(index: number, prevEmoji: string): Round {
  // 2..3 objets au début, jusqu'à 6..8 à la fin.
  const min = 2 + index;
  const count = min + Math.floor(Math.random() * 3); // min..min+2
  let emoji = FOODS[Math.floor(Math.random() * FOODS.length)];
  if (emoji === prevEmoji) emoji = FOODS[(FOODS.indexOf(emoji) + 1) % FOODS.length];

  const opts = new Set<number>([count]);
  while (opts.size < 3) {
    const delta = (Math.floor(Math.random() * 5) - 2) || 1; // -2..2 sans 0
    const candidate = count + delta;
    if (candidate >= 1) opts.add(candidate);
  }
  const options = [...opts].sort((a, b) => a - b);
  return { emoji, count, options };
}

function buildRounds(): Round[] {
  const out: Round[] = [];
  for (let i = 0; i < ROUNDS; i++) out.push(buildRound(i, out[i - 1]?.emoji ?? ""));
  return out;
}

export default function KidsCount({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const rounds = useMemo(buildRounds, []);
  const [step, setStep] = useState(0);
  const [correct, setCorrect] = useState(0);
  const [picked, setPicked] = useState<number | null>(null);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const lock = useRef(false);

  const r = rounds[step];

  const choose = (n: number) => {
    if (lock.current) return;
    lock.current = true;
    setPicked(n);
    const good = n === r.count;
    const nCorrect = good ? correct + 1 : correct;
    if (good) setCorrect(nCorrect);
    setTimeout(async () => {
      if (step + 1 >= ROUNDS) {
        setResult(await onWin(nCorrect));
      } else {
        setStep(step + 1);
        setPicked(null);
        lock.current = false;
      }
    }, 950);
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 20, padding: 24 }}>
      <div style={{ display: "flex", gap: 8 }}>
        {rounds.map((_, i) => (
          <span key={i} style={{ width: 12, height: 12, borderRadius: "50%", background: i < step ? colors.success : i === step ? "#fff" : "rgba(255,255,255,.25)" }} />
        ))}
      </div>

      <div style={{ textAlign: "center", font: "600 15px var(--font)", color: "rgba(255,255,255,.85)" }}>
        Combien y en a-t-il&nbsp;?
      </div>

      {/* tas d'objets à compter */}
      <div style={{ width: "100%", maxWidth: 300, minHeight: 150, background: "#fff", borderRadius: 26, boxShadow: "0 16px 40px rgba(0,0,0,.4)", display: "flex", flexWrap: "wrap", alignItems: "center", justifyContent: "center", gap: 8, padding: 18 }}>
        {Array.from({ length: r.count }, (_, i) => (
          <span key={i} style={{ fontSize: 40 }}>{r.emoji}</span>
        ))}
      </div>

      {/* choix de nombres */}
      <div style={{ display: "flex", gap: 14 }}>
        {r.options.map((n) => {
          const isAnswer = n === r.count;
          const isPicked = picked === n;
          const revealed = picked !== null;
          const bg = revealed && isAnswer ? colors.success : revealed && isPicked ? colors.danger : colors.brand;
          return (
            <button
              key={n}
              onClick={() => choose(n)}
              disabled={revealed}
              style={{
                width: 72,
                height: 72,
                borderRadius: 22,
                border: "none",
                background: bg,
                color: "#fff",
                font: "800 30px var(--font)",
                boxShadow: "0 8px 18px rgba(0,0,0,.28)",
                cursor: revealed ? "default" : "pointer",
                opacity: revealed && !isAnswer && !isPicked ? 0.5 : 1,
                transition: "background .2s, opacity .2s",
              }}
            >
              {n}
            </button>
          );
        })}
      </div>

      {picked !== null && (
        <div style={{ font: "700 16px var(--font)", color: picked === r.count ? colors.successSoft : "#FFB3A6" }}>
          {picked === r.count ? "Bravo ! 🎉" : `Il y en avait ${r.count}`}
        </div>
      )}

      {alreadyPlayed && picked === null && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`${correct} / ${ROUNDS} bonnes réponses`} />}
    </div>
  );
}
