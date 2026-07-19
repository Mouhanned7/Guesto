"use client";

import { useMemo, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Quiz Battle : duel « à la même table » sur un seul téléphone. L'écran est
 * partagé en deux (le panneau du haut est retourné pour le joueur d'en face).
 * Même question pour les deux — le plus rapide à toucher la bonne réponse
 * marque le point. 5 questions. Le score envoyé = celui du gagnant de la table
 * (0..5 → jusqu'à 200 pts, plafonné serveur).
 */

type Raw = { q: string; options: string[]; answer: number };
type Question = { q: string; options: string[]; correct: number };

const BANK: Raw[] = [
  { q: "L'harissa, c'est…", options: ["Sucré", "Piquant", "Salé sucré"], answer: 1 },
  { q: "Le couscous se cuit à la…", options: ["Poêle", "Vapeur", "Friture"], answer: 1 },
  { q: "La brik se plie en…", options: ["Triangle", "Boule", "Rouleau"], answer: 0 },
  { q: "Le thé tunisien se sert avec…", options: ["Pignons", "Cannelle", "Gingembre"], answer: 0 },
  { q: "Combien de côtés a une pizza carrée ?", options: ["3", "4", "5"], answer: 1 },
  { q: "La mloukhia est de couleur…", options: ["Rouge", "Verte", "Jaune"], answer: 1 },
  { q: "Le citron est plutôt…", options: ["Acide", "Sucré", "Amer"], answer: 0 },
  { q: "Le pain se fait avec…", options: ["Farine", "Sable", "Riz"], answer: 0 },
  { q: "Un espresso est un…", options: ["Café", "Thé", "Jus"], answer: 0 },
  { q: "La glace, on la garde au…", options: ["Four", "Congélateur", "Placard"], answer: 1 },
];

const TOTAL = 5;

function buildQuestions(): Question[] {
  const pool = [...BANK];
  for (let i = pool.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [pool[i], pool[j]] = [pool[j], pool[i]];
  }
  return pool.slice(0, TOTAL).map(({ q, options, answer }) => {
    const idx = options.map((_, i) => i);
    for (let i = idx.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [idx[i], idx[j]] = [idx[j], idx[i]];
    }
    return { q, options: idx.map((i) => options[i]), correct: idx.indexOf(answer) };
  });
}

type Player = "p1" | "p2";

export default function QuizBattle({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const questions = useMemo(buildQuestions, []);
  const [started, setStarted] = useState(false);
  const [qi, setQi] = useState(0);
  const [scores, setScores] = useState({ p1: 0, p2: 0 });
  const [locked, setLocked] = useState({ p1: false, p2: false });
  const [settled, setSettled] = useState(false);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const advancing = useRef(false);
  const scoresRef = useRef(scores);
  scoresRef.current = scores;

  const q = questions[qi];

  const advance = () => {
    if (advancing.current) return;
    advancing.current = true;
    setTimeout(async () => {
      if (qi + 1 >= TOTAL) {
        const { p1, p2 } = scoresRef.current;
        setResult(await onWin(Math.max(p1, p2)));
      } else {
        setQi((i) => i + 1);
        setLocked({ p1: false, p2: false });
        setSettled(false);
        advancing.current = false;
      }
    }, 1150);
  };

  const answer = (player: Player, idx: number) => {
    if (settled || locked[player]) return;
    if (idx === q.correct) {
      setScores((s) => ({ ...s, [player]: s[player] + 1 }));
      setSettled(true);
      advance();
    } else {
      const nextLocked = { ...locked, [player]: true };
      setLocked(nextLocked);
      if (nextLocked.p1 && nextLocked.p2) {
        setSettled(true);
        advance();
      }
    }
  };

  // ---- écran de départ ----
  if (!started) {
    return (
      <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 16, padding: 28 }}>
        <div style={{ fontSize: 54 }}>⚔️</div>
        <div style={{ textAlign: "center", font: "700 18px var(--font)", color: "#fff" }}>Quiz Battle</div>
        <div style={{ textAlign: "center", font: "500 13px/1.5 var(--font)", color: "rgba(255,255,255,.65)", maxWidth: 260 }}>
          Posez le téléphone entre vous. Le plus rapide à toucher la bonne réponse
          marque le point. 5 questions !
        </div>
        <button
          onClick={() => setStarted(true)}
          style={{ marginTop: 6, width: "100%", maxWidth: 260, height: 56, borderRadius: 18, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 8px 18px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)" }}
        >
          Commencer
        </button>
        {alreadyPlayed && (
          <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
            Déjà joué aujourd&apos;hui — les points ne seront pas recrédités.
          </div>
        )}
      </div>
    );
  }

  const Panel = ({ player, color, flip }: { player: Player; color: string; flip: boolean }) => (
    <div style={{ flex: 1, minHeight: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 12, padding: "14px 20px", transform: flip ? "rotate(180deg)" : undefined }}>
      <div style={{ display: "flex", alignItems: "center", gap: 10, font: "700 13px var(--font)", color }}>
        <span>{player === "p1" ? "Joueur 1" : "Joueur 2"}</span>
        <span style={{ font: "800 18px var(--font)", color: "#fff" }}>{scores[player]}</span>
      </div>
      <div style={{ textAlign: "center", font: "700 16px/1.3 var(--font)", color: "#fff", maxWidth: 300 }}>{q.q}</div>
      <div style={{ display: "flex", gap: 8, width: "100%", maxWidth: 320, justifyContent: "center" }}>
        {q.options.map((opt, i) => {
          const reveal = settled;
          const isCorrect = i === q.correct;
          const bg = reveal && isCorrect ? colors.success : locked[player] && !reveal ? "rgba(255,255,255,.15)" : color;
          return (
            <button
              key={i}
              onClick={() => answer(player, i)}
              disabled={settled || locked[player]}
              style={{
                flex: 1,
                minHeight: 54,
                padding: "6px 4px",
                borderRadius: 14,
                border: "none",
                background: bg,
                color: "#fff",
                font: "700 13px var(--font)",
                boxShadow: "0 6px 14px rgba(0,0,0,.25)",
                opacity: locked[player] && !reveal ? 0.5 : 1,
                cursor: settled || locked[player] ? "default" : "pointer",
                transition: "background .2s, opacity .2s",
              }}
            >
              {opt}
            </button>
          );
        })}
      </div>
      {locked[player] && !settled && (
        <div style={{ font: "600 11px var(--font)", color: "#FFB3A6" }}>Raté — attendez la suite</div>
      )}
    </div>
  );

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column" }}>
      <Panel player="p2" color="#E24C6E" flip />
      <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: 10, padding: "6px 0", background: "rgba(255,255,255,.06)" }}>
        <span style={{ font: "700 12px var(--font)", color: "rgba(255,255,255,.7)" }}>Question {qi + 1} / {TOTAL}</span>
      </div>
      <Panel player="p1" color="#2A6FDB" flip={false} />

      {result && (
        <GameOutcome
          result={result}
          onClose={() => setResult(null)}
          detail={
            scores.p1 === scores.p2 ? `Égalité ${scores.p1}–${scores.p2} 🤝`
            : `Joueur ${scores.p1 > scores.p2 ? 1 : 2} gagne ${Math.max(scores.p1, scores.p2)}–${Math.min(scores.p1, scores.p2)} 🏆`
          }
        />
      )}
    </div>
  );
}
