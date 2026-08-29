import Link from "next/link";
import type { Product } from "@/lib/types";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { thumb } from "@/data/images";
import Icon from "@/components/ui/Icon";
import FavoriteButton from "@/components/menu/FavoriteButton";
import AddToCartButton from "@/components/menu/AddToCartButton";

/**
 * Immersive dish card: full-bleed photo with a dark gradient, rating pill
 * (top-left), favourite heart (top-right) and name/price + add button overlaid
 * at the bottom. Used on Home (Popular Food) and the Category grid.
 */
export default function DishCard({
  product,
  width,
  height = 200,
  radius = 22,
  fixed = false,
  favorite,
}: {
  product: Product;
  width?: number;
  /** Nombre de pixels, ou toute valeur CSS (« var(--dish-h) ») pour une
   *  hauteur pilotée par la grille selon la largeur de l'écran. */
  height?: number | string;
  radius?: number;
  fixed?: boolean;
  /** État favori connu → cœur interactif persistant. Sinon cœur décoratif. */
  favorite?: boolean;
}) {
  return (
    <Link
      href={`/produit/${product.slug}`}
      style={{
        position: "relative",
        display: "block",
        width: width ?? "100%",
        height,
        flex: fixed ? "none" : undefined,
        borderRadius: radius,
        overflow: "hidden",
        boxShadow: "0 10px 26px rgba(23,19,28,.18)",
      }}
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img loading="lazy" decoding="async" src={thumb(product.image, 480, 600)} alt={product.name} style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover" }} />
      <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg, rgba(15,10,8,.18) 0%, rgba(15,10,8,0) 34%, rgba(15,10,8,.42) 64%, rgba(12,8,6,.9) 100%)" }} />

      {/* rating pill */}
      <div style={{ position: "absolute", top: 10, left: 10, display: "flex", alignItems: "center", gap: 3, height: 24, padding: "0 8px", borderRadius: 12, background: "rgba(20,15,12,.5)", backdropFilter: "blur(4px)" }}>
        <Icon name="star" size={12} color={colors.star} />
        <span style={{ font: "700 11px var(--font)", color: "#fff" }}>{product.rating.toFixed(1)}</span>
      </div>

      {/* favourite */}
      <div style={{ position: "absolute", top: 10, right: 10 }}>
        {favorite === undefined ? (
          <div style={{ width: 28, height: 28, borderRadius: "50%", background: "rgba(20,15,12,.4)", backdropFilter: "blur(4px)", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <Icon name={product.popular ? "heart" : "heartOutline"} size={14} color="#fff" />
          </div>
        ) : (
          <FavoriteButton productId={product.id} initialFavorite={favorite} variant="chip" />
        )}
      </div>

      {/* name / price / add */}
      <div style={{ position: "absolute", left: 13, right: 13, bottom: 13, display: "flex", alignItems: "flex-end", justifyContent: "space-between", gap: 8 }}>
        <div style={{ minWidth: 0 }}>
          <div style={{ font: "600 14px var(--font)", color: "#fff", lineHeight: 1.25, marginBottom: 5 }}>{product.name}</div>
          {/* En offre : le prix remisé d'abord, l'ancien barré à côté — sans
              le second, une remise ne se voit pas, c'est juste un prix. */}
          <div style={{ display: "flex", alignItems: "baseline", gap: 6, flexWrap: "wrap" }}>
            <span style={{ font: "800 16px var(--font)", color: "#fff" }}>
              {price(product.promoPrice ?? product.price)}
            </span>
            {product.promoPrice !== undefined && (
              <span style={{ font: "600 12px var(--font)", color: "rgba(255,255,255,.72)", textDecoration: "line-through" }}>
                {price(product.price)}
              </span>
            )}
          </div>
        </div>
        <AddToCartButton
          productId={product.id}
          productName={product.name}
          productSlug={product.slug}
          hasVariants={!!product.variants?.length}
        />
      </div>
    </Link>
  );
}
