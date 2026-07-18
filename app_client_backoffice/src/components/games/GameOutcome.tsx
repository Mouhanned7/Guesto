"use client";

import { colors } from "@/lib/theme";
import type { ClaimResult } from "@/lib/game-actions";

/**
 * Bandeau de résultat commun aux jeux : gain, "déjà joué", ou erreur.
 * Rendu centré au-dessus du jeu quand une partie se termine.
 */
export default function GameOutcome({
  result,
  onClose,
  detail,
}: {
  result: ClaimResult;
  onClose: () => void;
  /** Ligne de performance affichée sous le gain (ex. « Étages : 12 »). */
  detail?: string;
}) {
  const already = result.already;
  const error = result.error;
  const awarded = result.awarded ?? 0;

  return (
    <div style={{ position: "absolute", inset: 0, background: "rgba(10,7,14,.72)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 10, padding: 24 }}>
      <div style={{ width: "100%", maxWidth: 300, background: "#fff", borderRadius: 24, padding: "30px 24px", textAlign: "center", boxShadow: "0 20px 50px rgba(0,0,0,.4)" }}>
        {error ? (
          <>
            <div style={{ fontSize: 44 }}>⚠️</div>
            <div style={{ font: "700 18px var(--font)", color: colors.ink, margin: "12px 0 6px" }}>Oups</div>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>{error}</div>
          </>
        ) : already ? (
          <>
            <div style={{ fontSize: 44 }}>⏳</div>
            <div style={{ font: "700 18px var(--font)", color: colors.ink, margin: "12px 0 6px" }}>Déjà joué aujourd&apos;hui</div>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Revenez demain pour retenter votre chance !</div>
          </>
        ) : (
          <>
            <div style={{ fontSize: 46 }}>🎉</div>
            <div style={{ font: "800 30px var(--font)", color: colors.brand, margin: "10px 0 2px" }}>+{awarded} pts</div>
            {detail && (
              <div style={{ display: "inline-block", font: "700 12px var(--font)", color: colors.ink, background: "#F3F1EF", borderRadius: 20, padding: "5px 12px", margin: "2px 0 8px" }}>
                {detail}
              </div>
            )}
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Crédités sur votre cagnotte fidélité</div>
          </>
        )}

        <button
          onClick={onClose}
          style={{ marginTop: 22, width: "100%", height: 50, borderRadius: 25, border: "none", background: colors.brand, color: "#fff", font: "700 15px var(--font)" }}
        >
          Continuer
        </button>
      </div>
    </div>
  );
}
