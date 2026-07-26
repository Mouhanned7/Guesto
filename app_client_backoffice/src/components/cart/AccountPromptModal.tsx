"use client";

import Link from "next/link";
import { colors } from "@/lib/theme";
import OAuthButtons from "@/components/auth/OAuthButtons";

/**
 * Pop-up « créez un compte » — même esprit que celui de l'offre.
 * Utilisé quand un invité tente une action réservée aux comptes
 * (ex. payer avec ses points).
 */
export default function AccountPromptModal({
  title,
  message,
  onClose,
}: {
  title: string;
  message: string;
  onClose: () => void;
}) {
  return (
    <div
      role="dialog"
      aria-modal="true"
      onClick={onClose}
      style={{ position: "fixed", inset: 0, zIndex: 95, background: "rgba(20,15,12,.5)", backdropFilter: "blur(3px)", display: "flex", alignItems: "flex-end", animation: "offerBackdropIn .2s ease both" }}
    >
      <div
        onClick={(e) => e.stopPropagation()}
        style={{ width: "100%", background: "#fff", borderRadius: "26px 26px 0 0", padding: "22px 24px calc(26px + env(safe-area-inset-bottom, 0px))", boxShadow: "0 -20px 50px rgba(23,19,28,.22)", animation: "offerSheetIn .3s cubic-bezier(.4,0,.2,1) both" }}
      >
        <div style={{ width: 42, height: 5, borderRadius: 3, background: "#E7E2DE", margin: "0 auto 18px" }} />
        <div style={{ width: 56, height: 56, borderRadius: 17, background: "color-mix(in srgb, var(--brand, #F4682E) 10%, #fff)", display: "flex", alignItems: "center", justifyContent: "center", marginBottom: 16 }}>
          <span style={{ fontSize: 28 }}>🔒</span>
        </div>
        <div style={{ font: "800 21px var(--font)", color: colors.ink }}>{title}</div>
        <div style={{ font: "400 14px/1.55 var(--font)", color: colors.inkMute, marginTop: 8 }}>{message}</div>

        <div style={{ marginTop: 20, display: "flex", flexDirection: "column", gap: 10 }}>
          {/* Compte créé EN UN CLIC : c'est le moment clé du parcours (juste
              avant le paiement), on met Google en premier plutôt que d'envoyer
              le client remplir un formulaire. La session anonyme en cours est
              conservée (linkIdentity) → panier et points suivent. */}
          <OAuthButtons next="/paiement" />
          <Link href="/inscription" style={{ height: 52, borderRadius: 26, border: `1.5px solid ${colors.brand}`, color: colors.brand, font: "600 14px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}>
            Créer un compte avec un e-mail
          </Link>
          <Link href="/connexion" style={{ height: 46, color: colors.inkMute, font: "600 13px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}>
            J&apos;ai déjà un compte
          </Link>
          <button type="button" onClick={onClose} style={{ height: 44, background: "none", color: colors.inkMute, font: "600 13px var(--font)" }}>
            Plus tard
          </button>
        </div>
      </div>
    </div>
  );
}
