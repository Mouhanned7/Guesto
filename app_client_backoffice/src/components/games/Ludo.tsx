"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Ludo — version locale « à la même table » sur un seul téléphone.
 * 2 à 4 joueurs, contre l'ordinateur ou entre amis (on se passe le téléphone).
 * Règles : sortir de la base avec un 6, tour du plateau puis colonne maison,
 * capture d'un pion adverse (hors cases étoilées), rejeu sur 6 / capture / arrivée.
 * Le joueur 1 (rouge) = « Vous » : le score envoyé au serveur = nombre de pions
 * ramenés à la maison (0..4 → jusqu'à 200 pts, plafonné serveur).
 *
 * Simplification assumée pour le jeu de table : pas de « blocage » de paire —
 * atterrir sur des pions empilés les renvoie à la base.
 */

type Color = "red" | "green" | "yellow" | "blue";

// Boucle principale : 52 cases [ligne, colonne] sur une grille 15×15, sens horaire.
const PATH: [number, number][] = [
  [6, 1], [6, 2], [6, 3], [6, 4], [6, 5],
  [5, 6], [4, 6], [3, 6], [2, 6], [1, 6], [0, 6],
  [0, 7],
  [0, 8], [1, 8], [2, 8], [3, 8], [4, 8], [5, 8],
  [6, 9], [6, 10], [6, 11], [6, 12], [6, 13], [6, 14],
  [7, 14],
  [8, 14], [8, 13], [8, 12], [8, 11], [8, 10], [8, 9],
  [9, 8], [10, 8], [11, 8], [12, 8], [13, 8], [14, 8],
  [14, 7],
  [14, 6], [13, 6], [12, 6], [11, 6], [10, 6], [9, 6],
  [8, 5], [8, 4], [8, 3], [8, 2], [8, 1], [8, 0],
  [7, 0],
  [6, 0],
];

const START_IDX: Record<Color, number> = { red: 0, green: 13, yellow: 26, blue: 39 };
const SAFE = new Set([0, 13, 26, 39, 8, 21, 34, 47]);

// Colonnes maison (6 cases) menant au centre.
const HOME: Record<Color, [number, number][]> = {
  red: [[7, 1], [7, 2], [7, 3], [7, 4], [7, 5], [7, 6]],
  green: [[1, 7], [2, 7], [3, 7], [4, 7], [5, 7], [6, 7]],
  yellow: [[7, 13], [7, 12], [7, 11], [7, 10], [7, 9], [7, 8]],
  blue: [[13, 7], [12, 7], [11, 7], [10, 7], [9, 7], [8, 7]],
};

const BASE_ORIGIN: Record<Color, [number, number]> = {
  red: [0, 0], green: [0, 9], yellow: [9, 9], blue: [9, 0],
};
const SLOT: [number, number][] = [[1.5, 1.5], [1.5, 3.5], [3.5, 1.5], [3.5, 3.5]];

const HEX: Record<Color, string> = { red: "#E24C6E", green: "#2F9E44", yellow: "#E8A020", blue: "#2A6FDB" };
const LABEL: Record<Color, string> = { red: "Rouge", green: "Vert", yellow: "Jaune", blue: "Bleu" };
const SEATS: Record<number, Color[]> = {
  2: ["red", "yellow"],
  3: ["red", "green", "yellow"],
  4: ["red", "green", "yellow", "blue"],
};

const U = 100 / 15; // taille d'une case en %
const DICE_FACES = ["", "⚀", "⚁", "⚂", "⚃", "⚄", "⚅"];
const DONE = 56; // pas nécessaires pour finir un pion (0..50 boucle + 51..56 maison)

type PlayerCfg = { color: Color; cpu: boolean };

// steps: -1 base · 0..50 boucle · 51..56 maison (56 = arrivé)
function tokenCoord(color: Color, steps: number, tokenIndex: number): [number, number] {
  if (steps < 0) {
    const [br, bc] = BASE_ORIGIN[color];
    const [or, oc] = SLOT[tokenIndex];
    return [br + or, bc + oc];
  }
  if (steps <= 50) {
    const [r, c] = PATH[(START_IDX[color] + steps) % 52];
    return [r, c];
  }
  return HOME[color][steps - 51];
}

function movable(tokens: number[][], p: number, dice: number): number[] {
  const out: number[] = [];
  tokens[p].forEach((s, t) => {
    if (s < 0) { if (dice === 6) out.push(t); }
    else if (s < DONE && s + dice <= DONE) out.push(t);
  });
  return out;
}

function applyMove(tokens: number[][], p: number, t: number, dice: number, starts: number[]) {
  const nt = tokens.map((a) => a.slice());
  const s = nt[p][t];
  const dest = s < 0 ? 0 : s + dice;
  nt[p][t] = dest;

  let captured = 0;
  if (dest <= 50) {
    const idx = (starts[p] + dest) % 52;
    if (!SAFE.has(idx)) {
      for (let q = 0; q < nt.length; q++) {
        if (q === p) continue;
        for (let k = 0; k < 4; k++) {
          const os = nt[q][k];
          if (os >= 0 && os <= 50 && (starts[q] + os) % 52 === idx) {
            nt[q][k] = -1;
            captured++;
          }
        }
      }
    }
  }
  const extra = dice === 6 || captured > 0 || dest === DONE;
  const won = nt[p].every((x) => x === DONE);
  return { tokens: nt, extra, captured, won };
}

function cpuChoose(tokens: number[][], p: number, dice: number, moves: number[], starts: number[]): number {
  let best = moves[0];
  let bestScore = -Infinity;
  for (const t of moves) {
    const { tokens: nt, captured } = applyMove(tokens, p, t, dice, starts);
    const s = tokens[p][t];
    const dest = s < 0 ? 0 : s + dice;
    let sc = captured * 100;
    if (dest === DONE) sc += 80;
    if (s < 0) sc += 45; // sortir un pion de la base
    sc += dest; // progression
    if (sc > bestScore) { bestScore = sc; best = t; }
  }
  return best;
}

function DiePips({ value, color }: { value: number; color: string }) {
  return (
    <span style={{ font: `800 34px var(--font)`, color, lineHeight: 1 }}>{DICE_FACES[value] || "🎲"}</span>
  );
}

export default function Ludo({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [players, setPlayers] = useState<PlayerCfg[] | null>(null);
  const [tokens, setTokens] = useState<number[][]>([]);
  const [current, setCurrent] = useState(0);
  const [dice, setDice] = useState<number | null>(null);
  const [phase, setPhase] = useState<"roll" | "move" | "over">("roll");
  const [rolling, setRolling] = useState(false);
  const [msg, setMsg] = useState("");
  const [winner, setWinner] = useState<number | null>(null);
  const [result, setResult] = useState<ClaimResult | null>(null);

  const starts = useMemo(() => (players ? players.map((pl) => START_IDX[pl.color]) : []), [players]);
  const guard = useRef(false); // évite les résolutions concurrentes

  const begin = (count: number, cpu: boolean) => {
    const seats = SEATS[count];
    setPlayers(seats.map((color, i) => ({ color, cpu: cpu && i > 0 })));
    setTokens(seats.map(() => [-1, -1, -1, -1]));
    setCurrent(0);
    setDice(null);
    setPhase("roll");
    setMsg("");
    setWinner(null);
  };

  const next = (p: number) => (players ? (p + 1) % players.length : 0);

  const finish = async (nt: number[][], winIdx: number) => {
    setPhase("over");
    setWinner(winIdx);
    const yourHome = nt[0].filter((x) => x === DONE).length;
    setResult(await onWin(yourHome));
  };

  const endTurn = (extra: boolean, p: number) => {
    setDice(null);
    guard.current = false;
    if (extra) setPhase("roll");
    else { setCurrent(next(p)); setPhase("roll"); }
  };

  const doMove = (p: number, t: number, value: number) => {
    if (guard.current) return;
    guard.current = true;
    const { tokens: nt, extra, captured, won } = applyMove(tokens, p, t, value, starts);
    setTokens(nt);
    setMsg(captured > 0 ? "Capture ! Rejouez 🎯" : "");
    if (won) { finish(nt, p); return; }
    endTurn(extra, p);
  };

  const afterRoll = (p: number, value: number) => {
    const moves = movable(tokens, p, value);
    if (moves.length === 0) {
      setMsg(value === 6 ? "Aucun mouvement" : "Aucun mouvement possible");
      guard.current = true; // bloque toute action jusqu'au passage
      setTimeout(() => endTurn(false, p), 800);
    } else {
      setMsg("");
      setPhase("move");
    }
  };

  const startRoll = (p: number) => {
    if (phase !== "roll" || rolling || guard.current) return;
    setRolling(true);
    const value = 1 + Math.floor(Math.random() * 6);
    let ticks = 0;
    const iv = setInterval(() => {
      setDice(1 + Math.floor(Math.random() * 6));
      if (++ticks >= 6) {
        clearInterval(iv);
        setDice(value);
        setRolling(false);
        afterRoll(p, value);
      }
    }, 80);
  };

  // Automatisation des joueurs « ordinateur ».
  useEffect(() => {
    if (!players || phase === "over") return;
    const cpu = players[current]?.cpu;
    if (!cpu) return;
    if (phase === "roll" && !rolling && !guard.current) {
      const t = setTimeout(() => startRoll(current), 650);
      return () => clearTimeout(t);
    }
    if (phase === "move" && dice != null && !guard.current) {
      const value = dice;
      const t = setTimeout(() => {
        const moves = movable(tokens, current, value);
        if (moves.length) doMove(current, cpuChoose(tokens, current, value, moves, starts), value);
      }, 700);
      return () => clearTimeout(t);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [players, current, phase, rolling, dice]);

  // ---- écran de configuration ----
  const [count, setCount] = useState(2);
  if (!players) {
    return (
      <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 18, padding: 28 }}>
        <div style={{ fontSize: 52 }}>🎲</div>
        <div style={{ textAlign: "center", font: "700 18px var(--font)", color: "#fff" }}>Ludo</div>

        <div style={{ font: "600 13px var(--font)", color: "rgba(255,255,255,.65)" }}>Nombre de joueurs</div>
        <div style={{ display: "flex", gap: 10 }}>
          {[2, 3, 4].map((n) => (
            <button
              key={n}
              onClick={() => setCount(n)}
              style={{ width: 54, height: 54, borderRadius: 16, border: "none", background: count === n ? colors.brand : "rgba(255,255,255,.12)", color: "#fff", font: "800 20px var(--font)", boxShadow: count === n ? "0 8px 18px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)" : "none" }}
            >
              {n}
            </button>
          ))}
        </div>

        {/* aperçu des couleurs en jeu */}
        <div style={{ display: "flex", gap: 8 }}>
          {SEATS[count].map((c, i) => (
            <span key={c} style={{ display: "flex", alignItems: "center", gap: 5, font: "600 11px var(--font)", color: "rgba(255,255,255,.8)" }}>
              <span style={{ width: 12, height: 12, borderRadius: "50%", background: HEX[c] }} />
              {i === 0 ? "Vous" : LABEL[c]}
            </span>
          ))}
        </div>

        <div style={{ display: "flex", flexDirection: "column", gap: 12, width: "100%", maxWidth: 280, marginTop: 4 }}>
          <button onClick={() => begin(count, true)} style={{ height: 54, borderRadius: 18, border: "none", background: colors.brand, color: "#fff", font: "700 15px var(--font)", boxShadow: "0 8px 18px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)" }}>
            Contre l&apos;ordinateur
          </button>
          <button onClick={() => begin(count, false)} style={{ height: 54, borderRadius: 18, border: "none", background: "#fff", color: colors.ink, font: "700 15px var(--font)", boxShadow: "0 8px 18px rgba(0,0,0,.28)" }}>
            Entre amis (local)
          </button>
        </div>

        {alreadyPlayed && (
          <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
            Déjà joué aujourd&apos;hui — les points ne seront pas recrédités.
          </div>
        )}
      </div>
    );
  }

  // ---- positions de tous les pions (avec décalage si empilés) ----
  const placed = players.flatMap((pl, p) =>
    tokens[p].map((steps, t) => {
      const [row, col] = tokenCoord(pl.color, steps, t);
      return { p, t, color: pl.color, steps, row, col };
    })
  );
  const groups = new Map<string, number>();
  placed.forEach((tk) => {
    if (tk.steps >= 0) groups.set(`${tk.row},${tk.col}`, (groups.get(`${tk.row},${tk.col}`) ?? 0) + 1);
  });
  const seen = new Map<string, number>();

  const curColor = players[current].color;
  const isHumanTurn = !players[current].cpu && phase !== "over";
  const movableNow = phase === "move" && isHumanTurn && dice != null ? movable(tokens, current, dice) : [];

  const turnText = () => {
    if (phase === "over") return `${winner === 0 ? "Vous avez" : LABEL[players[winner!].color] + " a"} gagné !`;
    const who = current === 0 ? "Vous" : players[current].cpu ? "Ordinateur" : `Joueur ${current + 1}`;
    if (players[current].cpu) return `${who} (${LABEL[curColor]})…`;
    if (phase === "roll") return `${who} — lancez le dé`;
    return `${who} — choisissez un pion`;
  };

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 14, padding: 16, overflowY: "auto" }}>
      {/* bannière de tour */}
      <div style={{ display: "flex", alignItems: "center", gap: 8, font: "700 14px var(--font)", color: "#fff" }}>
        <span style={{ width: 14, height: 14, borderRadius: "50%", background: HEX[curColor], boxShadow: `0 0 0 3px ${HEX[curColor]}44` }} />
        {turnText()}
      </div>
      <div style={{ height: 14, font: "600 12px var(--font)", color: colors.successSoft }}>{msg}</div>

      {/* plateau */}
      <div style={{ position: "relative", width: "min(88vw, 340px)", aspectRatio: "1 / 1", background: "#fff", borderRadius: 16, boxShadow: "0 16px 40px rgba(0,0,0,.5)", overflow: "hidden" }}>
        {/* quadrants base */}
        {SEATS[players.length].map((c) => {
          const [br, bc] = BASE_ORIGIN[c];
          return (
            <div key={c}>
              <div style={{ position: "absolute", left: `${bc * U}%`, top: `${br * U}%`, width: `${6 * U}%`, height: `${6 * U}%`, background: HEX[c] }} />
              <div style={{ position: "absolute", left: `${(bc + 1) * U}%`, top: `${(br + 1) * U}%`, width: `${4 * U}%`, height: `${4 * U}%`, background: "#fff", borderRadius: 8 }} />
            </div>
          );
        })}

        {/* cases de la boucle */}
        {PATH.map(([r, c], i) => {
          const startColor = (Object.keys(START_IDX) as Color[]).find((col) => START_IDX[col] === i);
          const bg = startColor ? HEX[startColor] : "#fff";
          return (
            <div key={`p${i}`} style={{ position: "absolute", left: `${c * U}%`, top: `${r * U}%`, width: `${U}%`, height: `${U}%`, background: bg, border: "1px solid #E4E0DC", boxSizing: "border-box", display: "flex", alignItems: "center", justifyContent: "center" }}>
              {SAFE.has(i) && !startColor && <span style={{ fontSize: 9, opacity: 0.45 }}>★</span>}
            </div>
          );
        })}

        {/* colonnes maison */}
        {(Object.keys(HOME) as Color[]).filter((c) => SEATS[players.length].includes(c)).flatMap((c) =>
          HOME[c].map(([r, cc], i) => (
            <div key={`h${c}${i}`} style={{ position: "absolute", left: `${cc * U}%`, top: `${r * U}%`, width: `${U}%`, height: `${U}%`, background: HEX[c], opacity: 0.85, border: "1px solid #ffffff55", boxSizing: "border-box" }} />
          ))
        )}

        {/* centre */}
        <div style={{ position: "absolute", left: `${6 * U}%`, top: `${6 * U}%`, width: `${3 * U}%`, height: `${3 * U}%`, background: "conic-gradient(from 45deg," + HEX.green + " 0 90deg," + HEX.yellow + " 90deg 180deg," + HEX.blue + " 180deg 270deg," + HEX.red + " 270deg 360deg)", display: "flex", alignItems: "center", justifyContent: "center", fontSize: 16 }}>
          🏠
        </div>

        {/* pions */}
        {placed.map((tk) => {
          const key = `${tk.row},${tk.col}`;
          const n = groups.get(key) ?? 1;
          const gi = seen.get(key) ?? 0;
          if (tk.steps >= 0) seen.set(key, gi + 1);
          const spread = n > 1 ? (gi - (n - 1) / 2) * 0.34 : 0;
          const canMove = tk.p === current && movableNow.includes(tk.t);
          const cx = (tk.col + 0.5) * U + spread * U;
          const cy = (tk.row + 0.5) * U + (n > 1 ? spread * U * 0.4 : 0);
          const dotSize = tk.steps < 0 ? 0.62 : 0.74;
          return (
            <button
              key={`t${tk.p}-${tk.t}`}
              onClick={() => canMove && doMove(tk.p, tk.t, dice!)}
              disabled={!canMove}
              style={{
                position: "absolute",
                left: `${cx}%`,
                top: `${cy}%`,
                width: `${U * dotSize}%`,
                height: `${U * dotSize}%`,
                transform: "translate(-50%, -50%)",
                borderRadius: "50%",
                background: HEX[tk.color],
                border: "2px solid #fff",
                boxShadow: canMove ? `0 0 0 3px ${HEX[tk.color]}, 0 0 10px ${HEX[tk.color]}` : "0 2px 4px rgba(0,0,0,.4)",
                padding: 0,
                cursor: canMove ? "pointer" : "default",
                zIndex: canMove ? 5 : 3,
                animation: canMove ? "ludoPulse 1s infinite" : undefined,
              }}
            />
          );
        })}
      </div>

      {/* dé + progression */}
      <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
        <button
          onClick={() => isHumanTurn && phase === "roll" && startRoll(current)}
          disabled={!isHumanTurn || phase !== "roll" || rolling}
          style={{ width: 64, height: 64, borderRadius: 18, border: "none", background: "#fff", boxShadow: "0 8px 18px rgba(0,0,0,.35)", display: "flex", alignItems: "center", justifyContent: "center", cursor: isHumanTurn && phase === "roll" ? "pointer" : "default", opacity: isHumanTurn && phase === "roll" && !rolling ? 1 : 0.55 }}
        >
          <DiePips value={dice ?? 1} color={HEX[curColor]} />
        </button>
        <div style={{ display: "flex", flexDirection: "column", gap: 4 }}>
          {players.map((pl, i) => (
            <div key={i} style={{ display: "flex", alignItems: "center", gap: 6, font: "600 11px var(--font)", color: i === current ? "#fff" : "rgba(255,255,255,.5)" }}>
              <span style={{ width: 9, height: 9, borderRadius: "50%", background: HEX[pl.color] }} />
              <span>{i === 0 ? "Vous" : pl.cpu ? "Ordi" : `J${i + 1}`}</span>
              <span>· {tokens[i].filter((x) => x === DONE).length}/4 🏠</span>
            </div>
          ))}
        </div>
      </div>

      <style>{`@keyframes ludoPulse{0%,100%{opacity:1}50%{opacity:.6}}`}</style>

      {result && (
        <GameOutcome
          result={result}
          onClose={() => setResult(null)}
          detail={winner === 0 ? "Vous gagnez la partie ! 🏆" : `${tokens[0].filter((x) => x === DONE).length}/4 pion(s) à la maison`}
        />
      )}
    </div>
  );
}
