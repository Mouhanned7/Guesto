"use client";

import Link from "next/link";
import { colors, gradients } from "@/lib/theme";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";

// Fond de page pêche dérivé de la couleur primaire du thème.
const PAGE_BG =
  "linear-gradient(180deg, color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%, color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%, #F6F5F4 30%)";
const BRAND_SHADOW = (a: number) => `color-mix(in srgb, var(--brand, #F4682E) ${a}%, transparent)`;

/**
 * Programme de fidélité EN PRÉPARATION : l'écran l'annonce clairement
 * (« Coming soon ») sans afficher de solde ni de conversion. La signature du
 * composant est conservée (balance/isGuest) pour ne pas toucher les pages
 * appelantes — le jour du lancement, on rebranche l'écran complet.
 */
export default function PointsView({
  logo,
}: {
  balance?: number;
  isGuest?: boolean;
  logo: string;
}) {
  return (
    <div style={{ position: "absolute", inset: 0, background: PAGE_BG }}>
      <StatusBar />
      {/* `zIndex` : le bloc central ci-dessous est en `inset: 0` et recouvrait
          cet en-tête — le bouton retour ne recevait plus aucun clic. */}
      <div style={{ position: "relative", zIndex: 2, display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton size={40} fallback="/profil" />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Mes points</span>
        <Link href="/menu" aria-label="Menu" style={{ width: 40, height: 40, borderRadius: 13, display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={logo} alt="" style={{ width: "100%", height: "100%", objectFit: "contain" }} />
        </Link>
      </div>

      <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", padding: "0 34px", textAlign: "center", pointerEvents: "none" }}>
        <div style={{ width: 92, height: 92, borderRadius: "50%", background: gradients.brand, display: "flex", alignItems: "center", justifyContent: "center", boxShadow: `0 14px 30px ${BRAND_SHADOW(34)}` }}>
          <span style={{ fontSize: 44 }}>🎁</span>
        </div>
        <span style={{ marginTop: 22, padding: "6px 16px", borderRadius: 999, background: "#17131C", color: "#fff", font: "700 12px var(--font)", letterSpacing: ".08em" }}>
          COMING SOON
        </span>
        <div style={{ font: "800 21px var(--font)", color: colors.ink, marginTop: 14 }}>
          Points de fidélité
        </div>
        <div style={{ font: "400 14px/1.6 var(--font)", color: colors.inkMute, marginTop: 8, maxWidth: 300 }}>
          Cumulez des points à chaque commande et convertissez-les en réductions —
          le programme arrive très bientôt.
        </div>
        {/* Le conteneur ne capte pas les clics (voir plus haut) : on les
            réactive sur le seul élément interactif. */}
        <Link
          href="/menu"
          style={{ marginTop: 24, height: 54, padding: "0 34px", borderRadius: 27, background: colors.brand, color: "#fff", font: "700 15px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: `0 10px 24px ${BRAND_SHADOW(35)}`, pointerEvents: "auto" }}
        >
          Retour au menu
        </Link>
      </div>
    </div>
  );
}
