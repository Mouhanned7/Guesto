"use client";

import { useState, useEffect } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Jeu de mémoire : 8 paires d'emojis (grille 4×4). Le score (0..100) dépend du
 * nombre d'essais — un sans-faute (8 essais) vaut 100. Le serveur le convertit
 * en points (50..300).
 */

const EMOJIS = ["🍕", "🍔", "🍣", "🌮", "🍜", "🍰", "🥗", "🍩"];
const PAIRS = EMOJIS.length;

function shuffled(): string[] {
  const deck = [...EMOJIS, ...EMOJIS];
  for (let i = deck.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [deck[i], deck[j]] = [deck[j], deck[i]];
  }
  return deck;
}

function score(moves: number): number {
  return Math.max(30, Math.min(100, 100 - (moves - PAIRS) * 4));
}

export default function MemoryMatch({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [deck, setDeck] = useState<string[]>([]);
  const [flipped, setFlipped] = useState<number[]>([]);
  const [matched, setMatched] = useState<Set<number>>(new Set());
  const [lock, setLock] = useState(false);
  const [moves, setMoves] = useState(0);
  const [result, setResult] = useState<ClaimResult | null>(null);

  useEffect(() => {
    setDeck(shuffled());
  }, []);

  const flip = (i: number) => {
    if (lock || flipped.includes(i) || matched.has(i)) return;
    const next = [...flipped, i];
    setFlipped(next);

    if (next.length === 2) {
      setLock(true);
      const m = moves + 1;
      setMoves(m);
      const [a, b] = next;
      if (deck[a] === deck[b]) {
        setTimeout(() => {
          const ms = new Set(matched);
          ms.add(a);
          ms.add(b);
          setMatched(ms);
          setFlipped([]);
          setLock(false);
          if (ms.size === deck.length) {
            onWin(score(m)).then(setResult);
          }
        }, 450);
      } else {
        setTimeout(() => {
          setFlipped([]);
          setLock(false);
        }, 800);
      }
    }
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 18, padding: 24 }}>
      <div style={{ textAlign: "center", font: "600 13px var(--font)", color: "rgba(255,255,255,.72)" }}>
        Retrouvez les 8 paires · Essais&nbsp;: {moves}
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "repeat(4, 70px)", gap: 10 }}>
        {deck.map((emoji, i) => {
          const show = flipped.includes(i) || matched.has(i);
          return (
            <button
              key={i}
              onClick={() => flip(i)}
              style={{
                width: 70,
                height: 70,
                borderRadius: 14,
                border: "none",
                fontSize: 30,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                background: show ? "#fff" : "linear-gradient(135deg,#B9CCF2,#2A6FDB)",
                boxShadow: matched.has(i) ? `0 0 0 3px ${colors.success}` : "0 8px 18px rgba(0,0,0,.35)",
                transition: "background .2s",
              }}
            >
              {show ? emoji : ""}
            </button>
          );
        })}
      </div>

      <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.55)" }}>
        Moins d&apos;essais = plus de points.
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`Terminé en ${moves} essais`} />}
    </div>
  );
}
