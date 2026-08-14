"use client";

import { colors } from "@/lib/theme";
import { logout } from "@/lib/auth-actions";

/**
 * Garde-fou des pages du panel (les erreurs du layout remontent au parent).
 * Sans lui, une erreur serveur non rattrapée tombe sur le global-error
 * intégré de Next — bugué sous Turbopack en dev (module manquant du React
 * Client Manifest) → 500 illisible.
 */
export default function PanelError({
  error,
  unstable_retry,
}: {
  error: Error & { digest?: string };
  unstable_retry: () => void;
}) {
  return (
    <div style={{ minHeight: "60vh", display: "flex", alignItems: "center", justifyContent: "center", padding: 24, fontFamily: "var(--font)" }}>
      <div style={{ width: 440, maxWidth: "100%", background: "#fff", borderRadius: 24, padding: 40, boxShadow: "0 20px 50px rgba(23,19,28,.08)", textAlign: "center" }}>
        <h1 style={{ font: "700 22px var(--font)", color: colors.ink, margin: "0 0 10px" }}>Une erreur est survenue</h1>
        <p style={{ font: "400 14px/1.6 var(--font)", color: colors.inkSoft, margin: "0 0 26px" }}>
          {error.message || "Impossible de charger cette page du back-office."}
        </p>
        <div style={{ display: "flex", gap: 12 }}>
          <button
            type="button"
            onClick={() => unstable_retry()}
            style={{ flex: 1, height: 48, border: `1.5px solid ${colors.line}`, borderRadius: 14, background: "#fff", color: colors.ink, font: "600 15px var(--font)", cursor: "pointer" }}
          >
            Réessayer
          </button>
          {/* Un <form> et non un onClick : `logout()` se termine par une
              redirection, dont le signal doit être remis au routeur. Appelée
              depuis un gestionnaire de clic, elle finissait en promesse
              rejetée — un « échec » de plus sur l'écran d'erreur. */}
          <form action={logout} style={{ flex: 1, display: "flex" }}>
            <button
              type="submit"
              style={{ flex: 1, height: 48, border: "none", borderRadius: 14, background: colors.brand, color: "#fff", font: "600 15px var(--font)", cursor: "pointer" }}
            >
              Se déconnecter
            </button>
          </form>
        </div>
      </div>
    </div>
  );
}
