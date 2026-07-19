import Link from "next/link";
import type { Product } from "@/lib/types";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import Icon from "@/components/ui/Icon";
import StarRating from "@/components/ui/StarRating";

/** Horizontal favourite dish row. */
export default function FavoriteCard({
  product,
  kitchen,
}: {
  product: Product;
  kitchen: string;
}) {
  return (
    <Link
      href={`/produit/${product.slug}`}
      style={{ display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 12, marginBottom: 14 }}
    >
      <div style={{ width: 76, height: 76, borderRadius: 16, overflow: "hidden", flex: "none" }}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img loading="lazy" decoding="async" src={product.image} alt={product.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      </div>
      <div style={{ flex: 1 }}>
        <div style={{ font: "600 15px var(--font)", color: colors.ink }}>{product.name}</div>
        <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{kitchen}</div>
        <div style={{ display: "flex", alignItems: "center", gap: 12, marginTop: 8 }}>
          <StarRating value={product.rating} />
          <span style={{ font: "700 14px var(--font)", color: colors.brand }}>{price(product.price)}</span>
        </div>
      </div>
      <div style={{ width: 34, height: 34, borderRadius: "50%", background: colors.brand, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
        <Icon name="heart" size={17} color="#fff" />
      </div>
    </Link>
  );
}
