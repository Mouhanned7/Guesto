"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import Icon from "@/components/ui/Icon";
import { useCartCount, useMenuOnly } from "@/lib/menu-only";
import { FAB_BAS, FAB_TAILLE } from "@/lib/fab";

/**
 * Bouton PANIER flottant, présent sur tout l'écran client.
 *
 * Il remplace la barre du bas : cette barre coûtait 76 px de hauteur sur chaque
 * écran d'un téléphone, pour quatre onglets dont le convive n'en utilise qu'un
 * pendant son repas. Le panier — le seul geste qui compte à table — passe en
 * bouton flottant, à portée de pouce et toujours au même endroit.
 *
 * Monté UNE FOIS dans la coque : sans cela il faudrait l'ajouter à chaque
 * écran, et le premier oublié laisserait le convive sans accès à sa commande.
 *
 * Il s'efface là où il n'a rien à faire : sur le panier lui-même, sur le
 * paiement et la notation (le geste y est déjà l'action principale de
 * l'écran), et sur l'écran d'accueil — le convive vient d'arriver, il n'a rien
 * commandé, un panier vide n'y aurait rien à dire.
 */

/** Écrans où le bouton FLOTTANT ferait doublon avec l'action principale, ou
 *  n'a pas encore de sens. La fiche produit en fait partie : elle porte le
 *  même bouton, mais EN LIGNE dans sa barre d'action (variante `inline`). */
const MASQUE = ["/panier", "/paiement", "/notation", "/bienvenue", "/produit", "/messages"];

export default function CartFab({
  bottom = FAB_BAS,
  inline = false,
}: {
  bottom?: number;
  /**
   * `true` : bouton posé dans un flux, sans positionnement absolu — c'est
   * ainsi qu'il tient sur la même ligne que « Ajouter au panier ».
   */
  inline?: boolean;
}) {
  const path = usePathname();
  const menuOnly = useMenuOnly();
  const count = useCartCount();

  // Carte seule (fast-food) : il n'y a pas de panier du tout.
  if (menuOnly) return null;
  if (!inline && MASQUE.some((p) => path === p || path.startsWith(p + "/"))) return null;

  return (
    <Link
      href="/panier"
      aria-label={count > 0 ? `Mon panier, ${count} article${count > 1 ? "s" : ""}` : "Mon panier"}
      style={{
        // En ligne : il se range dans la barre d'action, sans se détacher.
        position: inline ? "relative" : "absolute",
        ...(inline ? {} : { right: 18, bottom, zIndex: 6 }),
        flex: "none",
        width: FAB_TAILLE,
        height: FAB_TAILLE,
        borderRadius: "50%",
        // COULEUR SECONDAIRE du restaurant : la principale est déjà celle des
        // boutons d'action (« Ajouter au panier »). Deux ronds orange côte à
        // côte se seraient confondus.
        background: "var(--brand-2, #F8964F)",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        boxShadow: "0 10px 24px rgba(23,19,28,.12)",
      }}
    >
      <Icon name="cart" size={25} color="#fff" strokeWidth={1.9} />
      {count > 0 && (
        <span
          style={{
            position: "absolute",
            top: -2,
            right: -2,
            minWidth: 22,
            height: 22,
            padding: "0 5px",
            borderRadius: 11,
            // ROUGE, et non blanc : une pastille blanche sur un rond coloré
            // se lit comme un trou dans le bouton, pas comme un compteur. Le
            // rouge est la convention du « nouveau à traiter », il se détache
            // de toutes les couleurs de marque du parc.
            background: "#E23A2E",
            color: "#fff",
            font: "700 12px/22px var(--font)",
            textAlign: "center",
            boxShadow: "0 0 0 2px #fff",
          }}
        >
          {count > 99 ? "99+" : count}
        </span>
      )}
    </Link>
  );
}
