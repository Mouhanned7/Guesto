"use client";

import Link from "next/link";
import { useState } from "react";
import { colors } from "@/lib/theme";
import { thumb } from "@/data/images";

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
  const [pressed, setPressed] = useState(false);
  const on = active || pressed;

  return (
    <Link
      href={href}
      onPointerDown={() => setPressed(true)}
      onPointerUp={() => setPressed(false)}
      onPointerLeave={() => setPressed(false)}
      style={{ textAlign: "center", display: "block" }}
    >
      <div
        style={{
          width: "100%",
          aspectRatio: "1",
          borderRadius: 18,
          overflow: "hidden",
          transition: "box-shadow .15s ease",
          boxShadow: on
            ? `0 0 0 2.5px ${colors.brand}, 0 8px 18px color-mix(in srgb, var(--brand, #F4682E) 28%, transparent)`
            : "0 6px 16px rgba(0,0,0,.10)",
        }}
      >
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img loading="lazy" decoding="async" src={thumb(image, 320, 320)} alt={name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      </div>
      <div
        style={{
          font: `${on ? 700 : 600} 12px var(--font)`,
          color: on ? colors.brand : "#333",
          marginTop: 7,
        }}
      >
        {name}
      </div>
    </Link>
  );
}
