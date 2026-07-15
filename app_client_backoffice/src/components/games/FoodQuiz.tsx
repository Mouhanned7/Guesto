"use client";

import { useEffect, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Quiz gourmand : 5 questions plus difficiles, chrono de 12 s par question.
 * Temps écoulé = mauvaise réponse. Le score (0..5) est envoyé au serveur qui
 * plafonne les points (40 pts/bonne réponse). Le client ne fixe pas le montant.
 */

type Question = { q: string; options: string[]; answer: number };
const PER_Q = 12;

const QUESTIONS: Question[] = [
  { q: "Le couscous du vendredi est traditionnellement servi…", options: ["Au poisson", "À l'agneau", "Les deux, selon les régions"], answer: 2 },
  { q: "L'harissa tire son piquant surtout…", options: ["Du poivre noir", "Du piment rouge séché", "Du gingembre"], answer: 1 },
  { q: "La mloukhia tunisienne est à base de…", options: ["Corète (jute) en poudre", "Épinards", "Blettes"], answer: 0 },
  { q: "Le bambalouni est…", options: ["Un beignet sucré", "Une soupe", "Un ragoût"], answer: 0 },
  { q: "Le tajine tunisien ressemble surtout à…", options: ["Un ragoût mijoté", "Une omelette au four", "Un dessert"], answer: 1 },
];

export default function FoodQuiz({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [step, setStep] = useState(0);
  const [score, setScore] = useState(0);
  const [picked, setPicked] = useState<number | null>(null);
  const [timeLeft, setTimeLeft] = useState(PER_Q);
  const [result, setResult] = useState<ClaimResult | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const lockRef = useRef(false); // évite double résolution (clic + timeout)

  const question = QUESTIONS[step];

  const resolve = (i: number | null, newScore: number) => {
    if (lockRef.current) return;
    lockRef.current = true;
    setPicked(i ?? -1); // -1 = temps écoulé (aucune réponse)
    setScore(newScore);
    setTimeout(async () => {
      if (step < QUESTIONS.length - 1) {
        setStep(step + 1);
        setPicked(null);
        setTimeLeft(PER_Q);
        lockRef.current = false;
      } else {
        setSubmitting(true);
        const res = await onWin(newScore);
        setSubmitting(false);
        setResult(res);
      }
    }, 750);
  };

  // Chrono par question.
  useEffect(() => {
    lockRef.current = false;
    const t = setInterval(() => {
      setTimeLeft((s) => {
        if (s <= 1) {
          clearInterval(t);
          resolve(null, score); // temps écoulé → faux
          return 0;
        }
        return s - 1;
      });
    }, 1000);
    return () => clearInterval(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [step]);

  const choose = (i: number) => {
    if (picked !== null || lockRef.current) return;
    resolve(i, i === question.answer ? score + 1 : score);
  };

  const pct = (timeLeft / PER_Q) * 100;

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", justifyContent: "center", padding: 24, gap: 18 }}>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", font: "600 13px var(--font)", color: "rgba(255,255,255,.7)" }}>
        <span>Question {step + 1} / {QUESTIONS.length}</span>
        <span>Score {score}</span>
      </div>

      {/* barre de temps */}
      <div style={{ height: 6, borderRadius: 4, background: "rgba(255,255,255,.15)", overflow: "hidden" }}>
        <div style={{ height: "100%", width: `${pct}%`, background: timeLeft <= 4 ? "#FF7A6B" : colors.brand, transition: "width 1s linear, background .2s" }} />
      </div>

      <div style={{ background: "#fff", borderRadius: 22, padding: "24px 22px", boxShadow: "0 14px 34px rgba(0,0,0,.4)" }}>
        <div style={{ font: "700 18px/1.35 var(--font)", color: colors.ink, marginBottom: 20 }}>{question.q}</div>
        <div style={{ display: "flex", flexDirection: "column", gap: 12 }}>
          {question.options.map((opt, i) => {
            const isPicked = picked === i;
            const isAnswer = i === question.answer;
            const show = picked !== null;
            const bg = show && isAnswer ? "#EAF7EF" : show && isPicked ? "#FDECEC" : "#F6F5F4";
            const border = show && isAnswer ? colors.success : show && isPicked ? colors.danger : "transparent";
            return (
              <button
                key={i}
                onClick={() => choose(i)}
                disabled={submitting || picked !== null}
                style={{ textAlign: "left", height: 52, padding: "0 18px", borderRadius: 14, background: bg, border: `1.5px solid ${border}`, font: "600 14px var(--font)", color: colors.ink }}
              >
                {opt}
              </button>
            );
          })}
        </div>
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — vos points ne seront pas recrédités.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`${score} / ${QUESTIONS.length} bonnes réponses`} />}
    </div>
  );
}
