"use client";

import { useMemo, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Quiz des petits : 6 questions « fruits & légumes » pour les enfants.
 * Pas de chrono (rythme libre), gros boutons colorés, encouragements.
 * Le score = nombre de bonnes réponses (0..6 → jusqu'à 180 pts, plafonné serveur).
 */

type Q = { emoji: string; answer: string; options: string[] };

const BANK: Q[] = [
  { emoji: "🍎", answer: "Pomme", options: ["Pomme", "Poire", "Carotte"] },
  { emoji: "🍌", answer: "Banane", options: ["Fraise", "Banane", "Citron"] },
  { emoji: "🥕", answer: "Carotte", options: ["Tomate", "Carotte", "Patate"] },
  { emoji: "🍓", answer: "Fraise", options: ["Fraise", "Cerise", "Raisin"] },
  { emoji: "🍇", answer: "Raisin", options: ["Prune", "Myrtille", "Raisin"] },
  { emoji: "🍅", answer: "Tomate", options: ["Pomme", "Tomate", "Poivron"] },
  { emoji: "🥦", answer: "Brocoli", options: ["Brocoli", "Salade", "Épinard"] },
  { emoji: "🍊", answer: "Orange", options: ["Citron", "Orange", "Abricot"] },
  { emoji: "🍉", answer: "Pastèque", options: ["Melon", "Pastèque", "Kiwi"] },
  { emoji: "🌽", answer: "Maïs", options: ["Blé", "Maïs", "Riz"] },
];

const ROUNDS = 6;
const CARD_COLORS = ["#FF922B", "#2F9E44", "#1C7ED6"];

function pickRounds(): Q[] {
  const a = [...BANK];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a.slice(0, ROUNDS);
}

export default function KidsQuiz({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const rounds = useMemo(pickRounds, []);
  const [step, setStep] = useState(0);
  const [correct, setCorrect] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const lock = useRef(false);

  const q = rounds[step];

  const choose = (opt: string) => {
    if (lock.current) return;
    lock.current = true;
    setPicked(opt);
    const good = opt === q.answer;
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
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 22, padding: 24 }}>
      {/* progression en pastilles */}
      <div style={{ display: "flex", gap: 8 }}>
        {rounds.map((_, i) => (
          <span key={i} style={{ width: 12, height: 12, borderRadius: "50%", background: i < step ? colors.success : i === step ? "#fff" : "rgba(255,255,255,.25)" }} />
        ))}
      </div>

      <div style={{ textAlign: "center", font: "600 15px var(--font)", color: "rgba(255,255,255,.85)" }}>
        Qu&apos;est-ce que c&apos;est&nbsp;?
      </div>

      {/* grand emoji */}
      <div style={{ width: 150, height: 150, borderRadius: 40, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 16px 40px rgba(0,0,0,.4)", fontSize: 84 }}>
        {q.emoji}
      </div>

      {/* réponses */}
      <div style={{ display: "flex", flexDirection: "column", gap: 12, width: "100%", maxWidth: 300 }}>
        {q.options.map((opt, i) => {
          const isAnswer = opt === q.answer;
          const isPicked = picked === opt;
          const revealed = picked !== null;
          const bg = revealed && isAnswer ? colors.success : revealed && isPicked ? colors.danger : CARD_COLORS[i % CARD_COLORS.length];
          return (
            <button
              key={opt}
              onClick={() => choose(opt)}
              disabled={revealed}
              style={{
                height: 60,
                borderRadius: 20,
                border: "none",
                background: bg,
                color: "#fff",
                font: "800 20px var(--font)",
                boxShadow: "0 8px 18px rgba(0,0,0,.28)",
                cursor: revealed ? "default" : "pointer",
                opacity: revealed && !isAnswer && !isPicked ? 0.55 : 1,
                transition: "background .2s, opacity .2s",
              }}
            >
              {opt}
              {revealed && isAnswer ? "  ✓" : revealed && isPicked ? "  ✗" : ""}
            </button>
          );
        })}
      </div>

      {picked && (
        <div style={{ font: "700 16px var(--font)", color: picked === q.answer ? colors.successSoft : "#FFB3A6" }}>
          {picked === q.answer ? "Bravo ! 🎉" : `C'était : ${q.answer}`}
        </div>
      )}

      {alreadyPlayed && !picked && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`${correct} / ${ROUNDS} bonnes réponses`} />}
    </div>
  );
}
