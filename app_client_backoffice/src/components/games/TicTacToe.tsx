"use client";

import { useEffect, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Morpion en duo : jeu « à la même table » sur un seul téléphone.
 * Deux modes — 2 joueurs (chacun son tour) ou contre l'ordinateur (IA imparfaite,
 * donc battable). Série en 3 manches. Le score envoyé au serveur = manches
 * gagnées par « Vous » / le joueur 1 (0..3 → jusqu'à 180 pts, plafonné serveur).
 */

type Mark = "🍕" | "🍔";
type Cell = Mark | null;
type Mode = "duo" | "cpu";

const YOU: Mark = "🍕"; // joueur 1 / vous
const OPP: Mark = "🍔"; // joueur 2 / ordinateur
const ROUNDS = 3;

const LINES = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8],
  [0, 3, 6], [1, 4, 7], [2, 5, 8],
  [0, 4, 8], [2, 4, 6],
];

function winnerOf(b: Cell[]): { mark: Mark; line: number[] } | null {
  for (const line of LINES) {
    const [a, c, d] = line;
    if (b[a] && b[a] === b[c] && b[a] === b[d]) return { mark: b[a] as Mark, line };
  }
  return null;
}

// Minimax pour l'IA (OPP maximise). Renvoie un score signé.
function minimax(b: Cell[], turn: Mark): number {
  const w = winnerOf(b);
  if (w) return w.mark === OPP ? 1 : -1;
  if (b.every((c) => c)) return 0;
  const scores = b
    .map((c, i) => {
      if (c) return null;
      const next = b.slice();
      next[i] = turn;
      return minimax(next, turn === OPP ? YOU : OPP);
    })
    .filter((s): s is number => s !== null);
  return turn === OPP ? Math.max(...scores) : Math.min(...scores);
}

function bestMove(b: Cell[]): number {
  const empty = b.map((c, i) => (c ? -1 : i)).filter((i) => i >= 0);
  // IA imparfaite : 25 % du temps elle joue au hasard → battable.
  if (Math.random() < 0.25) return empty[Math.floor(Math.random() * empty.length)];
  let best = -Infinity;
  let move = empty[0];
  for (const i of empty) {
    const next = b.slice();
    next[i] = OPP;
    const s = minimax(next, YOU);
    if (s > best) { best = s; move = i; }
  }
  return move;
}

export default function TicTacToe({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [mode, setMode] = useState<Mode | null>(null);
  const [board, setBoard] = useState<Cell[]>(Array(9).fill(null));
  const [turn, setTurn] = useState<Mark>(YOU);
  const [round, setRound] = useState(1);
  const [wins, setWins] = useState({ you: 0, opp: 0, draw: 0 });
  const [roundOver, setRoundOver] = useState(false);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const winsRef = useRef(wins);
  winsRef.current = wins;

  const win = winnerOf(board);
  const full = board.every((c) => c);
  const cpuThinking = mode === "cpu" && turn === OPP && !win && !full;

  // Fin de manche : mise à jour du score de série.
  useEffect(() => {
    if (roundOver) return;
    if (win || full) {
      setRoundOver(true);
      setWins((w) => ({
        you: w.you + (win?.mark === YOU ? 1 : 0),
        opp: w.opp + (win?.mark === OPP ? 1 : 0),
        draw: w.draw + (!win ? 1 : 0),
      }));
    }
  }, [win, full, roundOver]);

  // Coup de l'IA.
  useEffect(() => {
    if (!cpuThinking) return;
    const t = setTimeout(() => {
      setBoard((b) => {
        if (winnerOf(b) || b.every((c) => c)) return b;
        const move = bestMove(b);
        const next = b.slice();
        next[move] = OPP;
        return next;
      });
      setTurn(YOU);
    }, 520);
    return () => clearTimeout(t);
  }, [cpuThinking, board]);

  const play = (i: number) => {
    if (board[i] || win || full || roundOver) return;
    if (mode === "cpu" && turn !== YOU) return;
    const next = board.slice();
    next[i] = turn;
    setBoard(next);
    setTurn(turn === YOU ? OPP : YOU);
  };

  const nextRound = async () => {
    if (round >= ROUNDS) {
      setResult(await onWin(winsRef.current.you));
      return;
    }
    setRound(round + 1);
    setBoard(Array(9).fill(null));
    setTurn(YOU);
    setRoundOver(false);
  };

  // ---- écran de choix du mode ----
  if (!mode) {
    return (
      <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 16, padding: 28 }}>
        <div style={{ fontSize: 56 }}>{YOU} vs {OPP}</div>
        <div style={{ textAlign: "center", font: "700 18px var(--font)", color: "#fff" }}>Morpion en duo</div>
        <div style={{ textAlign: "center", font: "500 13px var(--font)", color: "rgba(255,255,255,.6)", marginBottom: 6 }}>
          Série de 3 manches
        </div>
        {([["cpu", "Contre l'ordinateur"], ["duo", "2 joueurs (à tour de rôle)"]] as [Mode, string][]).map(([m, label]) => (
          <button
            key={m}
            onClick={() => setMode(m)}
            style={{ width: "100%", maxWidth: 280, height: 56, borderRadius: 18, border: "none", background: m === "cpu" ? colors.brand : "#fff", color: m === "cpu" ? "#fff" : colors.ink, font: "700 15px var(--font)", boxShadow: "0 8px 18px rgba(0,0,0,.28)" }}
          >
            {label}
          </button>
        ))}
        {alreadyPlayed && (
          <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)", marginTop: 4 }}>
            Déjà joué aujourd&apos;hui — les points ne seront pas recrédités.
          </div>
        )}
      </div>
    );
  }

  const statusLabel = () => {
    if (win) return `${win.mark} gagne la manche !`;
    if (full) return "Manche nulle 🤝";
    if (mode === "cpu") return turn === YOU ? "À vous de jouer" : "L'ordinateur réfléchit…";
    return `Au tour de ${turn}`;
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 18, padding: 24 }}>
      {/* score de série */}
      <div style={{ display: "flex", alignItems: "center", gap: 16, font: "700 14px var(--font)", color: "#fff" }}>
        <span>{YOU} {wins.you}</span>
        <span style={{ font: "500 12px var(--font)", color: "rgba(255,255,255,.55)" }}>Manche {round}/{ROUNDS}</span>
        <span>{wins.opp} {OPP}</span>
      </div>

      <div style={{ font: "700 15px var(--font)", color: win ? colors.successSoft : "rgba(255,255,255,.85)", height: 20 }}>
        {statusLabel()}
      </div>

      {/* grille */}
      <div style={{ display: "grid", gridTemplateColumns: "repeat(3, 88px)", gridTemplateRows: "repeat(3, 88px)", gap: 8, background: "rgba(255,255,255,.1)", padding: 8, borderRadius: 20 }}>
        {board.map((c, i) => {
          const highlight = win?.line.includes(i);
          return (
            <button
              key={i}
              onClick={() => play(i)}
              disabled={!!c || !!win || full || cpuThinking}
              style={{
                width: 88,
                height: 88,
                borderRadius: 14,
                border: "none",
                background: highlight ? colors.success : "#fff",
                fontSize: 44,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                boxShadow: "0 6px 14px rgba(0,0,0,.25)",
                cursor: c || win || full ? "default" : "pointer",
                transition: "background .2s",
              }}
            >
              {c}
            </button>
          );
        })}
      </div>

      {roundOver && (
        <button
          onClick={nextRound}
          style={{ marginTop: 4, height: 50, padding: "0 30px", borderRadius: 25, border: "none", background: colors.brand, color: "#fff", font: "700 15px var(--font)", boxShadow: "0 8px 18px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)" }}
        >
          {round >= ROUNDS ? "Voir le résultat" : "Manche suivante →"}
        </button>
      )}

      {result && (
        <GameOutcome
          result={result}
          onClose={() => setResult(null)}
          detail={
            wins.you > wins.opp ? `Vous gagnez la série ${wins.you}–${wins.opp} 🏆`
            : wins.you < wins.opp ? `Série perdue ${wins.you}–${wins.opp}`
            : `Série à égalité ${wins.you}–${wins.opp}`
          }
        />
      )}
    </div>
  );
}
