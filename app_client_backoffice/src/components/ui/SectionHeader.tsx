import Link from "next/link";
import { colors } from "@/lib/theme";

/** "Popular Food ........ View All ›" section title row. */
export default function SectionHeader({
  title,
  action,
  href,
  muted = false,
}: {
  title: string;
  action?: string;
  href?: string;
  muted?: boolean;
}) {
  return (
    <div
      style={{
        display: "flex",
        justifyContent: "space-between",
        alignItems: "baseline",
        padding: "22px 24px 0",
      }}
    >
      <span style={{ font: "700 19px var(--font)", color: colors.ink }}>{title}</span>
      {action &&
        (href ? (
          <Link href={href} style={{ font: "500 13px var(--font)", color: muted ? colors.inkMute : colors.brand }}>
            {action}
          </Link>
        ) : (
          <span style={{ font: "500 13px var(--font)", color: muted ? colors.inkMute : colors.brand }}>{action}</span>
        ))}
    </div>
  );
}
