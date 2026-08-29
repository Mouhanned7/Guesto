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
 *
 * FIN DU CHARGEMENT — deux signaux, et il en fallait bien deux :
 *   • l'URL change → navigation aboutie ;
 *   • `renderId` change → le serveur a renvoyé un rendu frais.
 *
 * Ce second signal manquait, et c'est ce qui laissait le fil tourner après une
 * Server Action : elle ne change ni le chemin ni les paramètres, l'effet qui
 * les surveille ne se rejouait donc jamais. Le fil restait allumé jusqu'au
 * filet de sécurité — douze secondes à regarder charger quelque chose de déjà
 * fait en base. `renderId` est daté par le serveur à chaque rendu du layout :
 * il change forcément quand `revalidatePath` en provoque un nouveau.
 */
export default function ActionProgress({ renderId }: { renderId?: string }) {
  const [busy, setBusy] = useState(false);
  const pathname = usePathname();
  const params = useSearchParams();
  const timeout = useRef<ReturnType<typeof setTimeout> | null>(null);

  // Nouvelle URL ou nouveau rendu serveur : le geste a abouti.
  useEffect(() => {
    setBusy(false);
    if (timeout.current) clearTimeout(timeout.current);
  }, [pathname, params, renderId]);

  useEffect(() => {
    const start = () => {
      setBusy(true);
      // Filet : si rien ne revient (erreur réseau, action sans redirection),
      // on ne laisse pas l'interface bloquée sur un faux chargement.
      if (timeout.current) clearTimeout(timeout.current);
      // Filet ramené à 6 s : `renderId` éteint désormais le fil dès la réponse
      // du serveur, ce délai ne sert plus qu'aux cas où rien ne revient.
      timeout.current = setTimeout(() => setBusy(false), 6000);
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
    // Horodatage du DÉBUT du geste. Les écrans qui veulent ignorer l'écho de
    // leur propre écriture ont besoin d'une fenêtre COURTE : ce drapeau-ci,
    // lui, peut rester levé 12 s (le filet ci-dessus) — s'y fier seul figeait
    // le temps réel après chaque clic.
    if (busy) document.body.dataset.busyAt = String(Date.now());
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
