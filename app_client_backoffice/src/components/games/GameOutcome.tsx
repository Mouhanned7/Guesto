"use client";

import { colors } from "@/lib/theme";
import { useGameSession } from "./GameSessionContext";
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
  // Fourni par le tableau de bord des jeux ; null si le jeu est rendu ailleurs.
  const session = useGameSession();

  return (
    <div style={{ position: "absolute", inset: 0, background: "rgba(10,7,14,.72)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 10, padding: 24 }}>
      <div style={{ width: "100%", maxWidth: 300, background: "#fff", borderRadius: 24, padding: "30px 24px", textAlign: "center", boxShadow: "0 20px 50px rgba(0,0,0,.4)" }}>
        {error ? (
          <>
            <IconBadge tint="#FDECEC" color={colors.danger}>
              <circle cx="12" cy="12" r="9" />
              <path d="M12 7.5v5.5M12 16.4h.01" />
            </IconBadge>
            <div style={{ font: "700 18px var(--font)", color: colors.ink, margin: "14px 0 6px" }}>Oups</div>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>{error}</div>
          </>
        ) : already ? (
          <>
            <IconBadge tint="#F5F3F1" color="#8b8490">
              <circle cx="12" cy="12" r="9" />
              <path d="M12 7v5l3.2 2" />
            </IconBadge>
            <div style={{ font: "700 18px var(--font)", color: colors.ink, margin: "14px 0 6px" }}>Déjà joué aujourd&apos;hui</div>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Revenez demain pour retenter votre chance.</div>
          </>
        ) : (
          <>
            <IconBadge tint="color-mix(in srgb, var(--brand, #F4682E) 12%, #fff)" color={colors.brand}>
              <circle cx="12" cy="12" r="9" />
              <path d="M8 12.4l2.6 2.6L16 9.6" />
            </IconBadge>
            <div style={{ font: "800 30px var(--font)", color: colors.brand, margin: "12px 0 2px" }}>+{awarded} pts</div>
            {detail && (
              <div style={{ display: "inline-block", font: "700 12px var(--font)", color: colors.ink, background: "#F3F1EF", borderRadius: 20, padding: "5px 12px", margin: "2px 0 8px" }}>
                {detail}
              </div>
            )}
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Crédités sur votre cagnotte fidélité</div>
          </>
        )}

        {/* ---- Fin de partie : que faire maintenant ? ---------------------
            « Rejouer » remonte le jeu à neuf (le tableau de bord change sa
            clé) ; « Retour aux jeux » referme l'overlay. « Continuer » seul
            laissait le joueur bloqué sur l'écran terminé. */}
        <div style={{ marginTop: 22, display: "flex", flexDirection: "column", gap: 9 }}>
          {session ? (
            <>
              <button
                onClick={session.replay}
                style={{ width: "100%", height: 50, borderRadius: 14, border: "none", background: colors.brand, color: "#fff", font: "700 15px var(--font)" }}
              >
                Rejouer
              </button>
              <button
                onClick={session.exit}
                style={{ width: "100%", height: 46, borderRadius: 14, border: `1.5px solid ${colors.brand}`, background: "#fff", color: colors.brand, font: "600 14px var(--font)" }}
              >
                Retour aux jeux
              </button>
              <button
                onClick={onClose}
                style={{ width: "100%", height: 40, background: "none", color: colors.inkMute, font: "600 13px var(--font)" }}
              >
                Rester sur cet écran
              </button>
            </>
          ) : (
            <button
              onClick={onClose}
              style={{ width: "100%", height: 50, borderRadius: 14, border: "none", background: colors.brand, color: "#fff", font: "700 15px var(--font)" }}
            >
              Continuer
            </button>
          )}
        </div>
      </div>
    </div>
  );
}

/** Pastille d'icône sobre (cercle teinté + pictogramme vectoriel). */
function IconBadge({ tint, color, children }: { tint: string; color: string; children: React.ReactNode }) {
  return (
    <div style={{ width: 56, height: 56, borderRadius: "50%", background: tint, color, display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto" }}>
      <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
        {children}
      </svg>
    </div>
  );
}
