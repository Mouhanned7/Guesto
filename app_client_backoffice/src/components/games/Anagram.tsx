"use client";

import { useEffect, useRef, useState } from "react";
import { colors, gradients } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Anagramme culinaire : remettez les lettres d'un plat tunisien dans l'ordre
 * avant la fin du chrono. 6 manches ; le score = le nombre de mots trouvés
 * (jusqu'à 6 → 300 pts).
 */

const WORDS: { word: string; hint: string }[] = [
  { word: "BRIK", hint: "Feuille croustillante à l'œuf" },
  { word: "OJJA", hint: "Œufs, tomate et piment" },
  { word: "HARISSA", hint: "La sauce piquante emblématique" },
  { word: "COUSCOUS", hint: "Le plat de semoule du vendredi" },
  { word: "TAJINE", hint: "Sorte d'omelette au four (version tunisienne)" },
  { word: "LABLABI", hint: "Soupe de pois chiches du matin" },
];
const SECONDS = 25;

function scramble(word: string): string[] {
  const a = word.split("");
  for (let tries = 0; tries < 8; tries++) {
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    if (a.join("") !== word) break;
  }
  return a;
}

export default function Anagram({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [index, setIndex] = useState(0);
  const [pool, setPool] = useState<string[]>([]);
  const [order, setOrder] = useState<number[]>([]);
  const [solved, setSolved] = useState(0);
  const [timeLeft, setTimeLeft] = useState(SECONDS);
  const [wrong, setWrong] = useState(false);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const doneRef = useRef(false);

  // Refs pour que le chrono ne dépende que du mot courant (pas de reset à chaque lettre).
  const solvedRef = useRef(0);
  solvedRef.current = solved;
  const onWinRef = useRef(onWin);
  onWinRef.current = onWin;

  const current = WORDS[index];

  // Nouveau mot → mélange + réinitialise le chrono.
  useEffect(() => {
    setPool(scramble(current.word));
    setOrder([]);
    setTimeLeft(SECONDS);
  }, [index, current.word]);

  // Chrono (repart uniquement au changement de mot).
  useEffect(() => {
    if (doneRef.current) return;
    const t = setInterval(() => {
      setTimeLeft((s) => {
        if (s <= 1) {
          clearInterval(t);
          if (!doneRef.current) { doneRef.current = true; onWinRef.current(solvedRef.current).then(setResult); }
          return 0;
        }
        return s - 1;
      });
    }, 1000);
    return () => clearInterval(t);
  }, [index]);

  const pickSource = (i: number) => {
    if (doneRef.current || order.includes(i)) return;
    const next = [...order, i];
    setOrder(next);
    if (next.length === current.word.length) {
      const built = next.map((k) => pool[k]).join("");
      if (built === current.word) {
        const nSolved = solved + 1;
        setSolved(nSolved);
        if (index + 1 >= WORDS.length) {
          doneRef.current = true;
          onWin(nSolved).then(setResult);
        } else {
          setIndex(index + 1);
        }
      } else {
        setWrong(true);
        setTimeout(() => { setWrong(false); setOrder([]); }, 550);
      }
    }
  };

  const removeAt = (pos: number) => {
    if (doneRef.current) return;
    setOrder(order.filter((_, k) => k !== pos));
  };

  const slots = current?.word.length ?? 0;

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 20, padding: 24 }}>
      <div style={{ display: "flex", gap: 20, font: "600 13px var(--font)", color: "rgba(255,255,255,.72)" }}>
        <span>Mot {index + 1} / {WORDS.length}</span>
        <span style={{ color: timeLeft <= 5 ? "#FF7A6B" : "rgba(255,255,255,.72)" }}>⏱ {timeLeft}s</span>
        <span>Trouvés&nbsp;: {solved}</span>
      </div>

      <div style={{ textAlign: "center", font: "500 13px var(--font)", color: "rgba(255,255,255,.6)", maxWidth: 260 }}>
        Indice&nbsp;: {current?.hint}
      </div>

      {/* réponse en construction */}
      <div style={{ display: "flex", gap: 7, flexWrap: "wrap", justifyContent: "center" }}>
        {Array.from({ length: slots }, (_, pos) => {
          const src = order[pos];
          const filled = src !== undefined;
          return (
            <button
              key={pos}
              onClick={() => filled && removeAt(pos)}
              style={{
                width: 40,
                height: 48,
                borderRadius: 12,
                border: `2px solid ${wrong ? colors.danger : filled ? colors.brand : "rgba(255,255,255,.25)"}`,
                background: filled ? "#fff" : "rgba(255,255,255,.06)",
                color: colors.ink,
                font: "800 22px var(--font)",
                cursor: filled ? "pointer" : "default",
              }}
            >
              {filled ? pool[src] : ""}
            </button>
          );
        })}
      </div>

      {/* lettres disponibles */}
      <div style={{ display: "flex", gap: 8, flexWrap: "wrap", justifyContent: "center", maxWidth: 300 }}>
        {pool.map((ch, i) => {
          const used = order.includes(i);
          return (
            <button
              key={i}
              onClick={() => pickSource(i)}
              disabled={used}
              style={{
                width: 46,
                height: 52,
                borderRadius: 13,
                border: "none",
                background: used ? "rgba(255,255,255,.12)" : gradients.brand,
                color: used ? "rgba(255,255,255,.3)" : "#fff",
                font: "800 22px var(--font)",
                boxShadow: used ? "none" : "0 8px 16px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)",
                cursor: used ? "default" : "pointer",
              }}
            >
              {ch}
            </button>
          );
        })}
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`${solved} mot${solved > 1 ? "s" : ""} trouvé${solved > 1 ? "s" : ""}`} />}
    </div>
  );
}
