"use client";

import { useRouter } from "next/navigation";

/**
 * « Retour » qui retombe toujours quelque part.
 *
 * `router.back()` seul ne fait RIEN quand l'écran a été ouvert directement —
 * un QR scanné, un lien de plat partagé sur WhatsApp, un rechargement de page.
 * L'onglet n'a alors aucune entrée précédente, et le convive se retrouve
 * coincé sur la fiche : c'est exactement ce que produisait le lien de partage
 * d'un produit.
 *
 * Deux cas déclenchent le repli :
 *   • l'onglet n'a qu'une entrée d'historique (ouverture directe) ;
 *   • la page précédente appartient à un AUTRE site (arrivée depuis un lien
 *     Instagram, WhatsApp…) — revenir en arrière ferait sortir de l'app.
 *
 * Partagé entre le bouton d'en-tête et celui de la fiche produit : dupliqué,
 * l'un des deux finissait toujours par oublier le repli.
 */
export function useGoBack(fallback = "/menu") {
  const router = useRouter();

  return () => {
    if (typeof window === "undefined") return;

    if (window.history.length <= 1) {
      router.push(fallback);
      return;
    }

    // `document.referrer` reste vide lors des navigations internes de l'app :
    // on ne replie que sur une origine EXTERNE avérée, jamais sur son absence.
    try {
      const ref = document.referrer;
      if (ref && new URL(ref).origin !== window.location.origin) {
        router.push(fallback);
        return;
      }
    } catch {
      // Referrer illisible : on s'en tient à l'historique.
    }

    router.back();
  };
}
