import { colors } from "@/lib/theme";
import Icon from "./Icon";

/** Small "⭐ 4.9" chip used on cards and headers. */
export default function StarRating({
  value,
  size = 13,
  color = colors.ink,
  gap = 3,
  weight = 600,
}: {
  value: number;
  size?: number;
  color?: string;
  gap?: number;
  weight?: number;
}) {
  return (
    <span style={{ display: "inline-flex", alignItems: "center", gap, color, font: `${weight} 12px var(--font)` }}>
      <Icon name="star" size={size} color={colors.star} />
      {value.toFixed(1)}
    </span>
  );
}
