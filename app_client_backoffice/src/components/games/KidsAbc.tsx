"use client";

import { useMemo, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Abécédaire gourmand : 6 manches. On montre un aliment et son nom avec la
 * première lettre cachée ; l'enfant choisit la bonne lettre parmi trois.
 * Le score = nombre de bonnes réponses (0..6 → jusqu'à 180 pts, plafonné serveur).
 */

const WORDS: { emoji: string; word: string }[] = [
  { emoji: "🍎", word: "POMME" },
  { emoji: "🍌", word: "BANANE" },
  { emoji: "🥕", word: "CAROTTE" },
  { emoji: "🍊", word: "ORANGE" },
  { emoji: "🍇", word: "RAISIN" },
  { emoji: "🍓", word: "FRAISE" },
  { emoji: "🍒", word: "CERISE" },
  { emoji: "🥑", word: "AVOCAT" },
  { emoji: "🍅", word: "TOMATE" },
  { emoji: "🧀", word: "FROMAGE" },
];

const ROUNDS = 6;
const ALPHABET = "ABCDEFGHIJKLMNOPRSTV".split("");
const CARD_COLORS = ["#E8590C", "#1C7ED6", "#2F9E44"];

type Round = { emoji: string; word: string; answer: string; options: string[] };

function buildRounds(): Round[] {
  const pool = [...WORDS];
  for (let i = pool.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [pool[i], pool[j]] = [pool[j], pool[i]];
  }
  return pool.slice(0, ROUNDS).map(({ emoji, word }) => {
    const answer = word[0];
    const opts = new Set<string>([answer]);
    while (opts.size < 3) {
      const letter = ALPHABET[Math.floor(Math.random() * ALPHABET.length)];
      opts.add(letter);
    }
    const options = [...opts];
    for (let i = options.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [options[i], options[j]] = [options[j], options[i]];
    }
    return { emoji, word, answer, options };
  });
}

export default function KidsAbc({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const rounds = useMemo(buildRounds, []);
  const [step, setStep] = useState(0);
  const [correct, setCorrect] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const lock = useRef(false);

  const r = rounds[step];

  const choose = (letter: string) => {
    if (lock.current) return;
    lock.current = true;
    setPicked(letter);
    const good = letter === r.answer;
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

  const revealed = picked !== null;

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 20, padding: 24 }}>
      <div style={{ display: "flex", gap: 8 }}>
        {rounds.map((_, i) => (
          <span key={i} style={{ width: 12, height: 12, borderRadius: "50%", background: i < step ? colors.success : i === step ? "#fff" : "rgba(255,255,255,.25)" }} />
        ))}
      </div>

      <div style={{ textAlign: "center", font: "600 15px var(--font)", color: "rgba(255,255,255,.85)" }}>
        Par quelle lettre ça commence&nbsp;?
      </div>

      {/* aliment + mot à trou */}
      <div style={{ width: "100%", maxWidth: 300, background: "#fff", borderRadius: 26, boxShadow: "0 16px 40px rgba(0,0,0,.4)", display: "flex", flexDirection: "column", alignItems: "center", gap: 6, padding: "22px 18px" }}>
        <span style={{ fontSize: 72 }}>{r.emoji}</span>
        <div style={{ display: "flex", gap: 4, alignItems: "baseline" }}>
          <span style={{ font: "800 32px var(--font)", color: revealed ? colors.success : colors.brand, width: 26, textAlign: "center", borderBottom: `3px solid ${colors.brand}` }}>
            {revealed ? r.answer : "?"}
          </span>
          <span style={{ font: "800 28px var(--font)", color: colors.ink, letterSpacing: 1 }}>
            {r.word.slice(1).toLowerCase()}
          </span>
        </div>
      </div>

      {/* choix de lettres */}
      <div style={{ display: "flex", gap: 14 }}>
        {r.options.map((letter, i) => {
          const isAnswer = letter === r.answer;
          const isPicked = picked === letter;
          const bg = revealed && isAnswer ? colors.success : revealed && isPicked ? colors.danger : CARD_COLORS[i % CARD_COLORS.length];
          return (
            <button
              key={letter}
              onClick={() => choose(letter)}
              disabled={revealed}
              style={{
                width: 72,
                height: 72,
                borderRadius: 22,
                border: "none",
                background: bg,
                color: "#fff",
                font: "800 34px var(--font)",
                boxShadow: "0 8px 18px rgba(0,0,0,.28)",
                cursor: revealed ? "default" : "pointer",
                opacity: revealed && !isAnswer && !isPicked ? 0.5 : 1,
                transition: "background .2s, opacity .2s",
              }}
            >
              {letter}
            </button>
          );
        })}
      </div>

      {revealed && (
        <div style={{ font: "700 16px var(--font)", color: picked === r.answer ? colors.successSoft : "#FFB3A6" }}>
          {picked === r.answer ? "Bravo ! 🎉" : `${r.word} commence par ${r.answer}`}
        </div>
      )}

      {alreadyPlayed && !revealed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`${correct} / ${ROUNDS} bonnes réponses`} />}
    </div>
  );
}
