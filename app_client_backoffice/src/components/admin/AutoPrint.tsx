"use client";

import { useEffect } from "react";

/**
 * Lance l'impression dès que le ticket est peint.
 *
 * Monté uniquement quand l'URL porte `?auto=1` — c'est le cas quand on arrive
 * depuis le bouton « Imprimer » d'une commande, ou quand la caisse Windows
 * charge le ticket dans sa fenêtre invisible. Ouvrir le ticket à la main, pour
 * le relire, ne déclenche rien.
 *
 * Le double `requestAnimationFrame` n'est pas une précaution de style :
 * `window.print()` appelé avant la première peinture fige la boîte de dialogue
 * sur une page à moitié rendue, et certains navigateurs sortent alors un ticket
 * vide. On attend donc une frame complète.
 */
export default function AutoPrint() {
  useEffect(() => {
    const id = requestAnimationFrame(() => {
      requestAnimationFrame(() => window.print());
    });
    return () => cancelAnimationFrame(id);
  }, []);

  return null;
}
