"use client";

import { useEffect, useRef, useState } from "react";
import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";
import GameOutcome from "./GameOutcome";

/**
 * Empilage : un bloc glisse de gauche à droite, tapez « Poser » au bon moment.
 * Le débordement est rogné ; la vitesse augmente à chaque étage. Le score = le
 * nombre d'étages empilés (jusqu'à 20 → 500 pts). Timing pur.
 */

const W = 260; // largeur de la zone de jeu
const ROW_H = 24; // hauteur d'un étage
const VISIBLE = 11; // étages visibles
const START_W = 150;
const MAX_FLOORS = 20;

type Block = { left: number; width: number; color: string };

const palette = ["#F4682E", "#FBC02D", "#1F8A5B", "#2A6FDB", "#8A4FBE", "#F8964F"];

export default function TowerStack({
  alreadyPlayed,
  onWin,
}: {
  alreadyPlayed: boolean;
  onWin: (score: number) => Promise<ClaimResult>;
}) {
  const [stack, setStack] = useState<Block[]>([{ left: (W - START_W) / 2, width: START_W, color: palette[0] }]);
  const [movingLeft, setMovingLeft] = useState(0);
  const [over, setOver] = useState(false);
  const [result, setResult] = useState<ClaimResult | null>(null);

  const posRef = useRef(0);
  const dirRef = useRef(1);
  const speedRef = useRef(2.4);
  const widthRef = useRef(START_W);
  const runningRef = useRef(true);
  const stackRef = useRef(stack);
  stackRef.current = stack;

  // Boucle d'animation (le bloc mobile fait des allers-retours).
  useEffect(() => {
    let raf = 0;
    const loop = () => {
      if (runningRef.current) {
        let pos = posRef.current + dirRef.current * speedRef.current;
        const max = W - widthRef.current;
        if (pos <= 0) { pos = 0; dirRef.current = 1; }
        else if (pos >= max) { pos = max; dirRef.current = -1; }
        posRef.current = pos;
        setMovingLeft(pos);
      }
      raf = requestAnimationFrame(loop);
    };
    raf = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(raf);
  }, []);

  const floors = stack.length - 1;

  const finish = (finalStack: Block[]) => {
    runningRef.current = false;
    setOver(true);
    const s = finalStack.length - 1; // étages posés (base exclue)
    onWin(s).then(setResult);
  };

  const drop = () => {
    if (over || !runningRef.current) return;
    const top = stackRef.current[stackRef.current.length - 1];
    const mLeft = posRef.current;
    const w = widthRef.current;
    const newLeft = Math.max(mLeft, top.left);
    const newRight = Math.min(mLeft + w, top.left + top.width);
    const newW = newRight - newLeft;

    if (newW <= 6) {
      finish(stackRef.current); // raté : la tour s'écroule
      return;
    }

    const nextStack = [
      ...stackRef.current,
      { left: newLeft, width: newW, color: palette[stackRef.current.length % palette.length] },
    ];
    setStack(nextStack);

    // Préparer le prochain bloc.
    widthRef.current = newW;
    speedRef.current = Math.min(6.5, speedRef.current + 0.35);
    dirRef.current = 1;
    posRef.current = 0;
    setMovingLeft(0);

    if (nextStack.length - 1 >= MAX_FLOORS) {
      finish(nextStack); // sommet atteint 🎉
    }
  };

  const shift = Math.max(0, floors - (VISIBLE - 2)) * ROW_H;

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 18, padding: 24 }}>
      <div style={{ font: "700 15px var(--font)", color: "#fff" }}>Étages&nbsp;: {floors}</div>

      <div style={{ position: "relative", width: W, height: VISIBLE * ROW_H, borderRadius: 16, background: "rgba(255,255,255,.05)", overflow: "hidden", boxShadow: "inset 0 0 0 1px rgba(255,255,255,.08)" }}>
        {/* bloc mobile (au sommet), tant que la partie continue */}
        {!over && (
          <div
            style={{
              position: "absolute",
              left: movingLeft,
              bottom: (floors + 1) * ROW_H - shift,
              width: widthRef.current,
              height: ROW_H - 3,
              borderRadius: 6,
              background: palette[stack.length % palette.length],
              boxShadow: "0 4px 10px rgba(0,0,0,.4)",
            }}
          />
        )}
        {/* pile posée (base → sommet) */}
        {stack.map((b, i) => (
          <div
            key={i}
            style={{
              position: "absolute",
              left: b.left,
              bottom: i * ROW_H - shift,
              width: b.width,
              height: ROW_H - 3,
              borderRadius: 6,
              background: b.color,
              boxShadow: "0 3px 8px rgba(0,0,0,.32)",
            }}
          />
        ))}
      </div>

      <button
        onClick={drop}
        disabled={over}
        style={{ height: 54, padding: "0 46px", borderRadius: 27, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 12px 26px color-mix(in srgb, var(--brand, #F4682E) 40%, transparent)", opacity: over ? 0.6 : 1 }}
      >
        Poser
      </button>

      <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.55)", maxWidth: 240 }}>
        Alignez chaque bloc au bon moment — ça accélère à chaque étage.
      </div>

      {alreadyPlayed && (
        <div style={{ textAlign: "center", font: "500 12px var(--font)", color: "rgba(255,255,255,.6)" }}>
          Déjà joué aujourd&apos;hui — revenez demain.
        </div>
      )}

      {result && <GameOutcome result={result} onClose={() => setResult(null)} detail={`${floors} étage${floors > 1 ? "s" : ""} empilé${floors > 1 ? "s" : ""}`} />}
    </div>
  );
}
