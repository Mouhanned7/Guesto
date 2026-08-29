import Link from "next/link";
import type { Product } from "@/lib/types";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import StarRating from "@/components/ui/StarRating";
import FavoriteButton from "@/components/menu/FavoriteButton";
import AddToCartButton from "@/components/menu/AddToCartButton";
import { thumb } from "@/data/images";

/**
 * Ligne d'un plat favori.
 *
 * Le cœur est un VRAI bouton : il retire le plat des favoris sur place. Il
 * n'était qu'une pastille décorative — la page des favoris était donc la seule
 * d'où l'on ne pouvait pas en retirer un ; il fallait retrouver le plat dans le
 * menu. Le bouton d'ajout au panier suit la même logique : un favori, c'est un
 * plat qu'on recommande souvent.
 */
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
        <img loading="lazy" decoding="async" src={thumb(product.image, 200, 200)} alt={product.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      </div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ font: "600 15px var(--font)", color: colors.ink, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>{product.name}</div>
        <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{kitchen}</div>
        <div style={{ display: "flex", alignItems: "center", gap: 12, marginTop: 8 }}>
          <StarRating value={product.rating} />
          <span style={{ font: "700 14px var(--font)", color: colors.brand }}>
            {price(product.promoPrice ?? product.price)}
          </span>
          {product.promoPrice !== undefined && (
            <span style={{ font: "600 12px var(--font)", color: colors.inkMute, textDecoration: "line-through" }}>
              {price(product.price)}
            </span>
          )}
        </div>
      </div>
      <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 8, flex: "none" }}>
        {/* `initialFavorite` toujours vrai : cette liste ne contient que des
            favoris. Le retrait fait disparaître la ligne au prochain rendu. */}
        <FavoriteButton productId={product.id} initialFavorite variant="float" />
        <AddToCartButton productId={product.id} productName={product.name} productSlug={product.slug} hasVariants={!!product.variants?.length} flat />
      </div>
    </Link>
  );
}
