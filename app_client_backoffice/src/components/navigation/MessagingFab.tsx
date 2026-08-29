"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import Icon from "@/components/ui/Icon";
import { FAB_BAS_MESSAGES, FAB_TAILLE } from "@/lib/fab";

/**
 * Bouton MESSAGES flottant, avec sa pastille de messages non lus.
 *
 * Il s'efface sur l'écran de conversation lui-même : un raccourci vers la page
 * où l'on se trouve déjà ne mène nulle part, et il recouvrirait la saisie du
 * message. Le garde vit ICI, dans le composant, et non au point de montage :
 * c'est la seule place qui tienne quel que soit l'écran où on l'ajoutera —
 * la même leçon que le masque du bouton panier.
 */
const MASQUE = ["/messages"];

export default function MessagingFab({
  count = 3,
  bottom = FAB_BAS_MESSAGES,
}: {
  count?: number;
  bottom?: number;
}) {
  const path = usePathname();
  if (MASQUE.some((p) => path === p || path.startsWith(p + "/"))) return null;

  return (
    <Link
      href="/messages"
      style={{
        position: "absolute",
        right: 18,
        bottom,
        width: FAB_TAILLE,
        height: FAB_TAILLE,
        borderRadius: "50%",
        // Même couleur secondaire que le panier : les deux boutons flottants
        // forment une pile, ils doivent se lire comme une famille.
        background: "var(--brand-2, #F8964F)",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        boxShadow: "0 10px 24px rgba(23,19,28,.12)",
        zIndex: 5,
      }}
      aria-label="Messages"
    >
      <Icon name="message" size={26} color="#fff" strokeWidth={1.9} />
      {count > 0 && (
        <span
          style={{
            position: "absolute",
            top: -2,
            right: -2,
            minWidth: 20,
            height: 20,
            padding: "0 5px",
            borderRadius: 10,
            background: "#1F8A5B",
            color: "#fff",
            font: "700 11px var(--font)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            border: "2px solid #fff",
          }}
        >
          {count}
        </span>
      )}
    </Link>
  );
}
