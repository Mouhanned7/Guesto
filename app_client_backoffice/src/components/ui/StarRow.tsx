"use client";

import Icon from "./Icon";
import { colors } from "@/lib/theme";

/** A row of 5 tappable stars. */
export default function StarRow({
  value,
  onChange,
  size = 21,
  gap = 5,
}: {
  value: number;
  onChange?: (v: number) => void;
  size?: number;
  gap?: number;
}) {
  return (
    <div style={{ display: "flex", gap }}>
      {[1, 2, 3, 4, 5].map((i) => (
        <button key={i} onClick={() => onChange?.(i)} style={{ lineHeight: 0, padding: 0 }} aria-label={`${i} étoiles`}>
          <Icon name="star" size={size} color={i <= value ? colors.star : "#E2E2E2"} />
        </button>
      ))}
    </div>
  );
}
