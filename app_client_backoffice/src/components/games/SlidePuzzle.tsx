"use client";

import { useEffect, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Taquin culinaire 3×3 : reconstituez l'ordre 1→8 en faisant glisser les
 * tuiles vers la case vide. Le score (0..100) dépend des coups et du temps ;
 * le serveur le convertit en points (jusqu'à 400).
 */

const SIZE = 3;
const N = SIZE * SIZE; // 9 (dont 1 case vide = 0)
const SOLVED = [1, 2, 3, 4, 5, 6, 7, 8, 0];

const neighbors = (i: number): number[] => {
  const r = Math.floor(i / SIZE);
  const c = i % SIZE;
  const out: number[] = [];
  if (r > 0) out.push(i - SIZE);
  if (r < SIZE - 1) out.push(i + SIZE);
  if (c > 0) out.push(i - 1);
  if (c < SIZE - 1) out.push(i + 1);
  return out;
};

const isSolved = (b: number[]) => b.every((v, i) => v === SOLVED[i]);

/** Mélange par 80 coups légaux depuis l'état résolu → toujours solvable. */
function scramble(): number[] {
  const b = [...SOLVED];
  let empty = N - 1;
  let prev = -1;
  for (let k = 0; k < 80; k++) {
    const opts = neighbors(empty).filter((x) => x !== prev);
    const pick = opts[Math.floor(Math.random() * opts.length)];
    [b[empty], b[pick]] = [b[pick], b[empty]];
    prev = empty;
    empty = pick;
  }
  return isSolved(b) ? scramble() : b;
}

function score(moves: number, seconds: number): number {
  const raw = 100 - Math.max(0, moves - 25) - Math.floor(seconds / 4);
  return Math.max(20, Math.min(100, raw));
}

export default function SlidePuzzle({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [board, setBoard] = useState<number[]>([]);
  const [moves, setMoves] = useState(0);
  const [seconds, setSeconds] = useState(0);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const doneRef = useRef(false);
  const startRef = useRef(0);

  useEffect(() => {
    setBoard(scramble());
    startRef.current = Date.now();
    const t = setInterval(() => setSeconds(Math.floor((Date.now() - startRef.current) / 1000)), 1000);
    return () => clearInterval(t);
  }, []);

  const move = (i: number) => {
    if (doneRef.current) return;
    const empty = board.indexOf(0);
    if (!neighbors(empty).includes(i)) return;
    const next = [...board];
    [next[empty], next[i]] = [next[i], next[empty]];
    const m = moves + 1;
    setBoard(next);
    setMoves(m);
    if (isSolved(next)) {
      doneRef.current = true;
      const s = score(m, Math.floor((Date.now() - startRef.current) / 1000));
      onWin(s).then(setResult);
    }
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 20, padding: 24 }}>
      <div style={{ display: "flex", gap: 22, font: "600 13px var(--font)", color: "rgba(255,255,255,.72)" }}>
        <span>Coups&nbsp;: {moves}</span>
        <span>Temps&nbsp;: {seconds}s</span>
      </div>

      <div style={{ display: "grid", gridTemplateColumns: `repeat(${SIZE}, 84px)`, gridTemplateRows: `repeat(${SIZE}, 84px)`, gap: 8, background: "rgba(255,255,255,.06)", padding: 8, borderRadius: 18 }}>
        {board.map((v, i) => {
          const empty = v === 0;
          const goal = v === SOLVED[i];
          return (
            <button
              key={i}
              onClick={() => move(i)}
              disabled={empty}
              style={{
                width: 84,
                height: 84,
                borderRadius: 14,
                border: "none",
                cursor: empty ? "default" : "pointer",
                font: "800 26px var(--font)",
                color: "#fff",
                background: empty
                  ? "transparent"
                  : goal
                    ? "linear-gradient(135deg,#28a06a,#1F8A5B)"
                    : "linear-gradient(135deg,#F8964F,#F4682E)",
                boxShadow: empty ? "none" : "0 8px 18px rgba(0,0,0,.35)",
                transition: "background .15s",
              }}
            >
              {empty ? "" : v}
            </button>
          );
        })}
      </div>

      <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.55)", maxWidth: 240 }}>
        Rangez les tuiles de 1 à 8. Moins de coups = plus de points 🍽️
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`Résolu en ${moves} coups`} />}
    </div>
  );
}
