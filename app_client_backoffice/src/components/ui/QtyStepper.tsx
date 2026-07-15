"use client";

import { useState } from "react";
import type { CSSProperties } from "react";
import { colors } from "@/lib/theme";

const btn: CSSProperties = {
  width: 36,
  height: 36,
  borderRadius: 11,
  background: colors.brand,
  color: "#fff",
  font: "700 22px var(--font)",
  lineHeight: 0,
};

/** Quantity control (− 02 +) used on the product details screen. */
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

  return (
    <div style={{ display: "flex", alignItems: "center", gap: 18, marginTop: 8 }}>
      <button style={btn} onClick={() => set(q - 1)} aria-label="Diminuer">
        −
      </button>
      <span style={{ font: "700 17px var(--font)", color: colors.ink, minWidth: 24, textAlign: "center" }}>
        {pad(q)}
      </span>
      <button style={btn} onClick={() => set(q + 1)} aria-label="Augmenter">
        +
      </button>
    </div>
  );
}
