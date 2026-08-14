"use client";

import { useEffect, useRef, useState } from "react";
import { usePathname, useSearchParams } from "next/navigation";
import { colors } from "@/lib/theme";

/**
 * Retour visuel IMMÉDIAT sur chaque geste du back-office.
 *
 * Le panel est rendu côté serveur : entre l'appui et l'écran suivant, il y a
 * un aller-retour réseau (une commande à faire avancer, une page à ouvrir).
 * Sans signe de vie, l'owner appuie une deuxième fois — et déclenche deux fois
 * l'action.
 *
 * Deux signaux, posés une seule fois pour TOUT le panel :
 *   • un fil de progression en haut de l'écran, allumé dès le clic ;
 *   • le curseur « occupé » et les boutons légèrement estompés (globals.css).
 *
 * L'écoute est en phase de CAPTURE, sur le document : elle attrape aussi bien
 * les liens que les formulaires, sans qu'aucun bouton n'ait à être modifié.
 * Fin du chargement = l'URL a changé (navigation) ou le rendu serveur est
 * revenu (Server Action → `revalidatePath` → nouveau rendu du layout, donc de
 * ce composant, qui remet le compteur à zéro).
 */
export default function ActionProgress() {
  const [busy, setBusy] = useState(false);
  const pathname = usePathname();
  const params = useSearchParams();
  const timeout = useRef<ReturnType<typeof setTimeout> | null>(null);

  // Nouvelle URL ou nouveau rendu serveur : le geste a abouti.
  useEffect(() => {
    setBusy(false);
    if (timeout.current) clearTimeout(timeout.current);
  }, [pathname, params]);

  useEffect(() => {
    const start = () => {
      setBusy(true);
      // Filet : si rien ne revient (erreur réseau, action sans redirection),
      // on ne laisse pas l'interface bloquée sur un faux chargement.
      if (timeout.current) clearTimeout(timeout.current);
      timeout.current = setTimeout(() => setBusy(false), 12000);
    };

    const onClick = (e: MouseEvent) => {
      // Clic droit / molette / raccourci « nouvel onglet » : la page actuelle
      // ne bouge pas, il n'y a rien à annoncer.
      if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey) return;
      const el = (e.target as HTMLElement | null)?.closest?.("a, button");
      if (!el) return;
      if (el instanceof HTMLAnchorElement) {
        const href = el.getAttribute("href") ?? "";
        // Ancres, liens externes, téléchargements : aucun rendu serveur.
        if (!href.startsWith("/") || el.target === "_blank" || el.hasAttribute("download")) return;
      } else if (el instanceof HTMLButtonElement) {
        // Seuls les boutons qui SOUMETTENT déclenchent un aller-retour ; les
        // boutons d'interface (ouvrir un panneau, replier un filtre) sont
        // instantanés et n'ont rien à signaler.
        if (el.type !== "submit") return;
      }
      start();
    };

    document.addEventListener("click", onClick, true);
    document.addEventListener("submit", start, true);
    return () => {
      document.removeEventListener("click", onClick, true);
      document.removeEventListener("submit", start, true);
      if (timeout.current) clearTimeout(timeout.current);
    };
  }, []);

  useEffect(() => {
    document.body.dataset.busy = busy ? "1" : "";
  }, [busy]);

  return (
    <div
      aria-hidden
      style={{
        position: "fixed",
        top: 0,
        left: 0,
        right: 0,
        height: 3,
        zIndex: 200,
        pointerEvents: "none",
        opacity: busy ? 1 : 0,
        transition: "opacity .2s ease",
      }}
    >
      <span
        style={{
          display: "block",
          height: "100%",
          width: "38%",
          borderRadius: 3,
          background: `linear-gradient(90deg, transparent, ${colors.brand}, transparent)`,
          animation: busy ? "adminProgress 1.05s ease-in-out infinite" : "none",
        }}
      />
    </div>
  );
}
