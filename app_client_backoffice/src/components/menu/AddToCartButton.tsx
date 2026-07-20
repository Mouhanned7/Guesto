"use client";

import { useTransition } from "react";
import { colors } from "@/lib/theme";
import Icon from "@/components/ui/Icon";
import { addToCart } from "@/lib/order-actions";
import { useToast } from "@/components/ui/Toast";

/**
 * Pastille "+" des cartes plat : ajoute le produit à la sélection de la table.
 * Chaque clic ajoute une unité (les clics répétés incrémentent la quantité) et
 * affiche un toast « ajouté au panier » avec un raccourci vers le panier.
 * Placé dans une carte-lien → on stoppe la navigation au clic.
 */
export default function AddToCartButton({
  productId,
  productName,
}: {
  productId: string;
  productName: string;
}) {
  const [pending, start] = useTransition();
  const toast = useToast();

  const handleClick = (e: React.MouseEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (pending) return;
    start(async () => {
      const res = await addToCart(productId, 1);
      if (res.error) toast(res.error);
      else
        toast(`${res.qty ?? 1}× ${productName} dans le panier`, {
          href: "/panier",
          actionLabel: "Voir le panier",
        });
    });
  };

  return (
    <button
      type="button"
      onClick={handleClick}
      aria-label={`Ajouter ${productName} au panier`}
      style={{
        width: 30,
        height: 30,
        borderRadius: 10,
        background: colors.brand,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        flex: "none",
        boxShadow: "0 6px 14px color-mix(in srgb, var(--brand, #F4682E) 50%, transparent)",
        transform: pending ? "scale(.86)" : "scale(1)",
        transition: "transform .12s ease",
      }}
    >
      <Icon name="plus" size={15} color="#fff" strokeWidth={2.6} />
    </button>
  );
}
