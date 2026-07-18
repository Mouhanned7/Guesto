import { colors } from "@/lib/theme";
import { continueAsGuest } from "@/lib/client-auth-actions";

/**
 * « Continuer en tant qu'invité » : accès direct au menu sans compte
 * (session anonyme Supabase créée au passage quand c'est possible).
 * Server Component — le formulaire poste l'action serveur, aucun JS requis.
 */
export default function GuestButton() {
  return (
    <form action={continueAsGuest}>
      <button
        type="submit"
        style={{
          width: "100%",
          height: 50,
          marginTop: 12,
          borderRadius: 15,
          background: "transparent",
          border: "1.5px solid #d8d4d0",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          gap: 9,
          font: "600 14px var(--font)",
          color: colors.inkMute,
        }}
      >
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round">
          <circle cx="12" cy="8" r="4" />
          <path d="M4 21c0-4.4 3.6-8 8-8s8 3.6 8 8" />
        </svg>
        Continuer en tant qu&apos;invité
      </button>
    </form>
  );
}
