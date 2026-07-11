import Link from "next/link";
import { colors } from "@/lib/theme";

/** Square category tile from the "Mes catégories" grid. */
export default function CategoryTile({
  name,
  image,
  href,
  active = false,
}: {
  name: string;
  image: string;
  href: string;
  active?: boolean;
}) {
  return (
    <Link href={href} style={{ textAlign: "center", display: "block" }}>
      <div
        style={{
          width: "100%",
          aspectRatio: "1",
          borderRadius: 18,
          overflow: "hidden",
          boxShadow: active
            ? `0 0 0 2.5px ${colors.brand}, 0 8px 18px rgba(244,104,46,.28)`
            : "0 6px 16px rgba(0,0,0,.10)",
        }}
      >
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={image} alt={name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      </div>
      <div
        style={{
          font: `${active ? 700 : 600} 12px var(--font)`,
          color: active ? colors.brand : "#333",
          marginTop: 7,
        }}
      >
        {name}
      </div>
    </Link>
  );
}
