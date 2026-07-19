import { redirect } from "next/navigation";
import { colors } from "@/lib/theme";
import { logout } from "@/lib/auth-actions";
import { getSession } from "@/lib/session";

/**
 * Session connectée mais sans accès au back-office : rôle non-owner (ex.
 * client Google) ou compte owner sans restaurant associé. Hors du groupe
 * (panel) pour ne pas dépendre de getOwner — seule issue proprement gérée :
 * se déconnecter puis revenir à /admin/login.
 */
export default async function AccesRefusePage() {
  const session = await getSession();
  if (!session) redirect("/admin/login");

  return (
    <div style={{ height: "100dvh", background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", padding: 24, fontFamily: "var(--font)" }}>
      <div style={{ width: 440, maxWidth: "100%", background: "#fff", borderRadius: 24, padding: 40, boxShadow: "0 20px 50px rgba(23,19,28,.08)", textAlign: "center" }}>
        <div style={{ width: 56, height: 56, borderRadius: 16, background: colors.peachB, display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto 20px" }}>
          <svg width="26" height="26" viewBox="0 0 24 24" fill="none" style={{ stroke: colors.brand }} strokeWidth="2">
            <rect x="4" y="10" width="16" height="10" rx="2" />
            <path d="M8 10V7a4 4 0 018 0v3" />
          </svg>
        </div>
        <h1 style={{ font: "700 22px var(--font)", color: colors.ink, margin: "0 0 10px" }}>Accès refusé</h1>
        <p style={{ font: "400 14px/1.6 var(--font)", color: colors.inkSoft, margin: "0 0 6px" }}>
          Le compte <strong>{session.email}</strong> (rôle&nbsp;: {session.role}) n&apos;est pas un
          compte propriétaire, ou aucun restaurant ne lui est associé.
        </p>
        <p style={{ font: "400 13px/1.6 var(--font)", color: colors.inkMute, margin: "0 0 26px" }}>
          Déconnectez-vous puis reconnectez-vous avec un compte propriétaire.
        </p>
        <form action={logout}>
          <button
            type="submit"
            style={{ width: "100%", height: 48, border: "none", borderRadius: 14, background: colors.brand, color: "#fff", font: "600 15px var(--font)", cursor: "pointer" }}
          >
            Changer de compte
          </button>
        </form>
      </div>
    </div>
  );
}
