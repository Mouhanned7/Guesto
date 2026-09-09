"use client";

import { useCallback, useEffect, useRef, useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { FAB_BAS } from "@/lib/fab";

/**
 * Rafraîchir l'écran : en tirant vers le bas, ou d'un bouton.
 *
 * ── Pourquoi il en faut un ─────────────────────────────────────────────────
 * Installée en PWA, l'App Client n'a plus la barre du navigateur : le geste de
 * rechargement natif d'Android et d'iOS disparaît avec elle. Le convive qui
 * doute de ce qu'il voit — sa commande est-elle vraiment passée ? — n'a alors
 * plus aucun moyen de forcer une relecture. `OrderLive` couvre le panier, mais
 * lui seul : le menu, les offres et les points restent sur ce qu'ils ont
 * chargé.
 *
 * ── Le conteneur qui défile n'est PAS la fenêtre ───────────────────────────
 * Les écrans client sont posés en `absolute; inset: 0` dans la coque, et c'est
 * un `div` intérieur qui porte `overflow-y: auto`. Lire `window.scrollY`
 * donnerait toujours zéro : le geste se déclencherait au milieu d'une liste,
 * en plein défilement. On remonte donc depuis l'élément touché jusqu'au
 * premier ancêtre réellement défilant, et on n'arme le geste que si CELUI-LÀ
 * est en haut.
 *
 * ── Positionnement ─────────────────────────────────────────────────────────
 * Tout est en `absolute`, jamais en `fixed` : sur un ordinateur, l'app tient
 * dans un cadre de 420 px au milieu de l'écran, et un élément `fixed` irait se
 * coller en haut du navigateur, hors du téléphone. Le composant doit donc être
 * monté DANS la couche positionnée du layout client.
 */

/** Course à parcourir pour déclencher. Assez pour ne pas partir tout seul. */
const SEUIL = 72;

/** Course maximale : au-delà, le doigt tire dans le vide. */
const MAX = 112;

/**
 * Le doigt avance deux fois plus que l'indicateur. Sans ce frein, le geste
 * part au moindre effleurement et on ne peut plus défiler vers le haut.
 */
const FREIN = 0.5;

/** Le premier ancêtre qui défile vraiment, ou la page à défaut. */
function conteneurDefilant(depart: EventTarget | null): Element {
  let n = depart instanceof Element ? depart : null;
  while (n && n !== document.body) {
    const s = getComputedStyle(n);
    if (/(auto|scroll)/.test(s.overflowY) && n.scrollHeight > n.clientHeight + 1) {
      return n;
    }
    n = n.parentElement;
  }
  return document.scrollingElement ?? document.documentElement;
}

export default function PullToRefresh() {
  const router = useRouter();
  const [tire, setTire] = useState(0);
  const [enCours, startTransition] = useTransition();

  // Refs et non state : lues dans des écouteurs natifs, à chaque `touchmove`.
  // Un state y forcerait un re-rendu par pixel parcouru.
  const depart = useRef<{ y: number; x: number } | null>(null);
  const arme = useRef(false);
  // Le tirage EN COURS, doublé en ref. `tire` sert au rendu ; s'il servait
  // aussi aux écouteurs, l'effet dépendrait de lui et se rejouerait à chaque
  // pixel parcouru — détachant puis rattachant les écouteurs en plein geste,
  // au risque de perdre le `touchend` qui déclenche le rafraîchissement.
  const tireRef = useRef(0);

  const rafraichir = useCallback(() => {
    // `router.refresh()` ne rend pas de promesse. Enveloppé dans une
    // transition, c'est `enCours` qui dit quand le serveur a fini de rendre —
    // sans quoi l'indicateur disparaîtrait avant les nouvelles données.
    startTransition(() => router.refresh());
  }, [router]);

  useEffect(() => {
    const debut = (e: TouchEvent) => {
      if (enCours || e.touches.length !== 1) return;
      const c = conteneurDefilant(e.target);
      // `<= 0` et non `=== 0` : iOS renvoie des valeurs négatives pendant son
      // rebond élastique.
      arme.current = c.scrollTop <= 0;
      depart.current = { y: e.touches[0].clientY, x: e.touches[0].clientX };
    };

    const bouge = (e: TouchEvent) => {
      const d = depart.current;
      if (!d || !arme.current || enCours) return;

      const dy = e.touches[0].clientY - d.y;
      const dx = e.touches[0].clientX - d.x;

      // Vers le haut, ou franchement de biais : ce n'est pas notre geste. On
      // désarme au lieu de continuer à surveiller — sinon un défilement qui
      // repasse par zéro déclencherait le rafraîchissement en pleine lecture.
      if (dy <= 0 || Math.abs(dx) > Math.abs(dy)) {
        arme.current = false;
        tireRef.current = 0;
        setTire(0);
        return;
      }

      // Le défilement natif doit s'arrêter, sinon la page part vers le bas en
      // même temps que l'indicateur. D'où l'écouteur non passif.
      if (e.cancelable) e.preventDefault();
      const v = Math.min(dy * FREIN, MAX);
      tireRef.current = v;
      setTire(v);
    };

    const fin = () => {
      const assez = tireRef.current >= SEUIL;
      depart.current = null;
      arme.current = false;
      tireRef.current = 0;
      setTire(0);
      if (assez) rafraichir();
    };

    // `passive: false` sur `touchmove` UNIQUEMENT : c'est le seul qui appelle
    // `preventDefault`. Les autres restent passifs, donc sans coût pour le
    // défilement.
    window.addEventListener("touchstart", debut, { passive: true });
    window.addEventListener("touchmove", bouge, { passive: false });
    window.addEventListener("touchend", fin, { passive: true });
    window.addEventListener("touchcancel", fin, { passive: true });
    return () => {
      window.removeEventListener("touchstart", debut);
      window.removeEventListener("touchmove", bouge);
      window.removeEventListener("touchend", fin);
      window.removeEventListener("touchcancel", fin);
    };
  }, [enCours, rafraichir]);

  const progression = Math.min(tire / SEUIL, 1);
  const visible = tire > 0 || enCours;

  return (
    <>
      {/* ---- L'indicateur tiré ------------------------------------------ */}
      <div
        aria-hidden
        style={{
          position: "absolute",
          top: 0,
          left: 0,
          right: 0,
          height: 0,
          display: "flex",
          justifyContent: "center",
          zIndex: 40,
          pointerEvents: "none",
        }}
      >
        <div
          style={{
            marginTop: enCours ? 18 : Math.max(tire - 34, 0),
            width: 38,
            height: 38,
            borderRadius: "50%",
            background: "#fff",
            boxShadow: "0 6px 18px rgba(23,19,28,.18)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            opacity: visible ? 1 : 0,
            // Pendant le geste, le doigt commande : aucune transition, sinon
            // l'indicateur traîne derrière lui. Elle ne sert qu'au retour.
            transition: tire > 0 ? "none" : "opacity .2s ease, margin-top .2s ease",
          }}
        >
          <svg
            width="19"
            height="19"
            viewBox="0 0 24 24"
            fill="none"
            stroke="var(--brand)"
            strokeWidth="2.4"
            strokeLinecap="round"
            style={{
              transform: enCours ? undefined : `rotate(${progression * 270}deg)`,
              // Franchi le seuil : l'anneau se remplit. Un signal AVANT de
              // lâcher — sinon on ne sait pas si on a assez tiré.
              opacity: enCours ? 1 : 0.35 + progression * 0.65,
              animation: enCours ? "guesto-tourne .8s linear infinite" : undefined,
            }}
          >
            <path d="M21 12a9 9 0 11-2.6-6.4" />
            <path d="M21 3v6h-6" />
          </svg>
        </div>
      </div>

      {/* ---- Le bouton, pour qui ne peut pas tirer ------------------------
          Sur ordinateur il n'y a pas de geste tactile, et dans une liste déjà
          défilée le convive devrait remonter tout en haut avant de pouvoir
          tirer. En bas à GAUCHE : la droite est occupée par le panier et les
          messages, et un bouton secondaire n'a pas à leur disputer la place. */}
      <button
        type="button"
        onClick={rafraichir}
        disabled={enCours}
        aria-label="Rafraîchir l'écran"
        title="Rafraîchir"
        style={{
          position: "absolute",
          left: 18,
          bottom: FAB_BAS,
          width: 44,
          height: 44,
          borderRadius: "50%",
          border: "none",
          background: "rgba(255,255,255,.92)",
          backdropFilter: "blur(6px)",
          boxShadow: "0 6px 18px rgba(23,19,28,.16)",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          cursor: enCours ? "default" : "pointer",
          zIndex: 6,
          opacity: enCours ? 0.6 : 1,
        }}
      >
        <svg
          width="19"
          height="19"
          viewBox="0 0 24 24"
          fill="none"
          stroke="var(--brand)"
          strokeWidth="2.4"
          strokeLinecap="round"
          style={{ animation: enCours ? "guesto-tourne .8s linear infinite" : undefined }}
        >
          <path d="M21 12a9 9 0 11-2.6-6.4" />
          <path d="M21 3v6h-6" />
        </svg>
      </button>

      <style>{`@keyframes guesto-tourne { to { transform: rotate(360deg) } }`}</style>
    </>
  );
}
