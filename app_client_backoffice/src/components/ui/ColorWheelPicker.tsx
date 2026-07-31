"use client";

import { useEffect, useRef, useState } from "react";

/**
 * Roue chromatique (teinte en couronne, saturation au centre) + curseur de
 * luminosité + code hexadécimal libre. Utilisée par le back-office owner et
 * le superadmin pour choisir les deux couleurs du thème (primaire et
 * secondaire) : n'importe quelle couleur reste atteignable, soit à la roue,
 * soit en tapant le #RRGGBB exact de la marque.
 */

/** #RRGGBB → teinte 0-360, saturation 0-1, valeur 0-1 (modèle HSV). */
function hexToHsv(hex: string): { h: number; s: number; v: number } {
  const r = parseInt(hex.slice(1, 3), 16) / 255;
  const g = parseInt(hex.slice(3, 5), 16) / 255;
  const b = parseInt(hex.slice(5, 7), 16) / 255;
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const d = max - min;
  let h = 0;
  if (d > 0) {
    if (max === r) h = 60 * (((g - b) / d) % 6);
    else if (max === g) h = 60 * ((b - r) / d + 2);
    else h = 60 * ((r - g) / d + 4);
  }
  return { h: (h + 360) % 360, s: max === 0 ? 0 : d / max, v: max };
}

/** HSV → #RRGGBB. */
function hsvToHex(h: number, s: number, v: number): string {
  const f = (n: number) => {
    const k = (n + h / 60) % 6;
    const c = v - v * s * Math.max(0, Math.min(k, 4 - k, 1));
    return Math.round(c * 255)
      .toString(16)
      .padStart(2, "0");
  };
  return `#${f(5)}${f(3)}${f(1)}`.toUpperCase();
}

export default function ColorWheelPicker({
  value,
  onPick,
  disabled = false,
  size = 168,
}: {
  value: string;
  onPick: (hex: string) => void;
  disabled?: boolean;
  size?: number;
}) {
  const safe = /^#[0-9a-fA-F]{6}$/.test(value) ? value.toUpperCase() : "#F4682E";
  const { h, s, v } = hexToHsv(safe);
  const [text, setText] = useState(safe);
  useEffect(() => setText(safe), [safe]);
  const wheelRef = useRef<HTMLDivElement>(null);

  const pickAt = (clientX: number, clientY: number) => {
    const el = wheelRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const cx = rect.width / 2;
    const dx = clientX - rect.left - cx;
    const dy = clientY - rect.top - cx;
    const sat = Math.min(1, Math.hypot(dx, dy) / cx);
    // Angle horaire depuis le haut — rouge à midi, comme la couronne CSS.
    const hue = ((Math.atan2(dy, dx) * 180) / Math.PI + 90 + 360) % 360;
    onPick(hsvToHex(hue, sat, v === 0 ? 1 : v));
  };

  const onPointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (disabled) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    pickAt(e.clientX, e.clientY);
  };

  const commit = (raw: string) => {
    let t = raw.trim();
    if (/^[0-9a-fA-F]{6}$/.test(t)) t = `#${t}`; // « F4682E » accepté sans #
    if (/^#[0-9a-fA-F]{6}$/.test(t)) onPick(t.toUpperCase());
  };

  // Poignée : angle = teinte (horaire depuis le haut), rayon = saturation.
  const rad = (h * Math.PI) / 180;
  const handleX = size / 2 + (s * size) / 2 * Math.sin(rad);
  const handleY = size / 2 - (s * size) / 2 * Math.cos(rad);

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 12, alignItems: "center", opacity: disabled ? 0.45 : 1, width: size + 16 }}>
      {/* Roue dans sa couronne blanche (rendu façon capture maquette) */}
      <div style={{ padding: 8, borderRadius: "50%", background: "#fff", boxShadow: "0 6px 18px rgba(23,19,28,.14)" }}>
        <div
          ref={wheelRef}
          onPointerDown={onPointerDown}
          onPointerMove={(e) => {
            if (!disabled && e.buttons === 1) pickAt(e.clientX, e.clientY);
          }}
          role="slider"
          aria-label="Roue chromatique : teinte et saturation"
          aria-valuetext={safe}
          style={{
            width: size,
            height: size,
            borderRadius: "50%",
            position: "relative",
            cursor: disabled ? "not-allowed" : "crosshair",
            touchAction: "none",
            background:
              "radial-gradient(circle closest-side, #fff 0%, rgba(255,255,255,0) 100%), " +
              "conic-gradient(from 0deg, hsl(0,100%,50%), hsl(60,100%,50%), hsl(120,100%,50%), hsl(180,100%,50%), hsl(240,100%,50%), hsl(300,100%,50%), hsl(360,100%,50%))",
          }}
        >
          {/* Assombrissement global = valeur HSV courante */}
          <div style={{ position: "absolute", inset: 0, borderRadius: "50%", background: "#000", opacity: 1 - v, pointerEvents: "none" }} />
          <div
            style={{
              position: "absolute",
              left: handleX - 9,
              top: handleY - 9,
              width: 18,
              height: 18,
              borderRadius: "50%",
              background: safe,
              border: "3px solid #fff",
              boxShadow: "0 1px 5px rgba(0,0,0,.35)",
              pointerEvents: "none",
            }}
          />
        </div>
      </div>

      {/* Luminosité — indispensable pour les couleurs sombres (#15100C…) */}
      <input
        type="range"
        min={0}
        max={100}
        value={Math.round(v * 100)}
        disabled={disabled}
        onChange={(e) => onPick(hsvToHex(h, s, Number(e.target.value) / 100))}
        aria-label="Luminosité"
        style={{ width: size, accentColor: safe, cursor: disabled ? "not-allowed" : "pointer" }}
      />

      {/* Pastille + code hexadécimal, comme la maquette */}
      <div style={{ display: "flex", alignItems: "center", gap: 8, border: "1px solid #E4DFDA", borderRadius: 11, padding: "6px 10px", background: disabled ? "#F5F3F1" : "#fff" }}>
        <span style={{ width: 22, height: 22, borderRadius: "50%", background: safe, flex: "none", boxShadow: "inset 0 0 0 1px rgba(0,0,0,.08)" }} />
        <input
          value={text}
          disabled={disabled}
          onChange={(e) => {
            setText(e.target.value);
            commit(e.target.value);
          }}
          onBlur={() => setText(safe)}
          maxLength={7}
          spellCheck={false}
          aria-label="Code hexadécimal de la couleur"
          placeholder="#F4682E"
          style={{ width: 78, border: "none", outline: "none", font: "600 13px var(--font)", color: "#1A1520", background: "transparent", textTransform: "uppercase" }}
        />
      </div>
    </div>
  );
}
