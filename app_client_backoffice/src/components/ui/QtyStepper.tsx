"use client";

import { useState } from "react";
import type { CSSProperties } from "react";
import { colors } from "@/lib/theme";

/**
 * Contrôle de quantité (− 01 +) de l'écran détail produit : pilule claire, le
 * « − » en pastille pêche (accent thème), le « + » en pastille pleine.
 */
export default function QtyStepper({
  initial = 2,
  min = 1,
  onChange,
}: {
  initial?: number;
  min?: number;
  onChange?: (q: number) => void;
}) {
  const [q, setQ] = useState(initial);
  const set = (n: number) => {
    const v = Math.max(min, n);
    setQ(v);
    onChange?.(v);
  };
  const pad = (n: number) => (n < 10 ? `0${n}` : `${n}`);

  const round: CSSProperties = {
    width: 40,
    height: 40,
    borderRadius: 13,
    display: "flex",
    alignItems: "center",
    justifyContent: "center",
    font: "700 22px var(--font)",
    lineHeight: 0,
    flex: "none",
  };

  return (
    <div
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: 6,
        padding: 6,
        borderRadius: 18,
        background: colors.peachB,
      }}
    >
      <button
        style={{ ...round, background: colors.peachA, color: colors.brand }}
        onClick={() => set(q - 1)}
        aria-label="Diminuer"
        disabled={q <= min}
      >
        −
      </button>
      <span style={{ font: "700 17px var(--font)", color: colors.ink, minWidth: 30, textAlign: "center" }}>
        {pad(q)}
      </span>
      <button
        style={{ ...round, background: colors.brand, color: "#fff" }}
        onClick={() => set(q + 1)}
        aria-label="Augmenter"
      >
        +
      </button>
    </div>
  );
}
