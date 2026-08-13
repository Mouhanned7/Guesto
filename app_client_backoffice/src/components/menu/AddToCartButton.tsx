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
  flat = false,
}: {
  productId: string;
  productName: string;
  /** Ombre neutre (liste des favoris) au lieu du halo couleur de marque. */
  flat?: boolean;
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
      else if (res.pendingValidation)
        // Commande déjà confirmée : l'ajout doit être validé par le serveur.
        toast(`${productName} envoyé au serveur pour validation`, {
          href: "/panier",
          actionLabel: "Voir le panier",
        });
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
      aria-busy={pending}
      style={{
        width: 30,
        height: 30,
        borderRadius: 10,
        background: colors.brand,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        flex: "none",
        boxShadow: flat ? "0 4px 10px rgba(0,0,0,.10)" : "0 6px 14px color-mix(in srgb, var(--brand, #F4682E) 50%, transparent)",
        transform: pending ? "scale(.86)" : "scale(1)",
        transition: "transform .12s ease",
        cursor: pending ? "default" : "pointer",
      }}
    >
      {pending ? (
        /* Latence réseau : anneau qui tourne — le client VOIT que l'ajout est
           en cours au lieu de retaper « + » dans le vide. */
        <span
          aria-hidden
          style={{
            width: 14,
            height: 14,
            borderRadius: "50%",
            border: "2.5px solid rgba(255,255,255,.35)",
            borderTopColor: "#fff",
            animation: "loaderSpin .7s linear infinite",
          }}
        />
      ) : (
        <Icon name="plus" size={15} color="#fff" strokeWidth={2.6} />
      )}
    </button>
  );
}
