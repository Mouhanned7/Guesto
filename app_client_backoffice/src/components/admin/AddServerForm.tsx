"use client";

import { useActionState } from "react";
import Link from "next/link";
import { colors } from "@/lib/theme";
import {
  lookupServer,
  inviteServer,
  type LookupState,
  type ActionState,
} from "@/lib/admin-actions";

/**
 * Ajout d'un serveur à l'équipe en deux temps :
 * 1. recherche par code unique SRV-XXXX (communiqué par le serveur) ;
 * 2. aperçu du profil trouvé → envoi de l'invitation (lien `pending`,
 *    le serveur accepte/refuse depuis son App Serveur).
 */
export default function AddServerForm() {
  const [lookup, lookupAction, searching] = useActionState<LookupState, FormData>(lookupServer, {});
  const [invite, inviteAction, inviting] = useActionState<ActionState, FormData>(inviteServer, {});

  const found = lookup.found;
  const canInvite = !!found && !found.alreadyLinked;

  return (
    <div style={{ width: 440, maxWidth: "92vw", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", overflow: "hidden", fontFamily: "var(--font)" }}>
      <div style={{ padding: "24px 28px 0", display: "flex", alignItems: "center", justifyContent: "space-between" }}>
        <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>Ajouter un serveur</div>
        <Link href="/admin/serveurs" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }} aria-label="Fermer">
          <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
        </Link>
      </div>

      <div style={{ padding: "6px 28px 0", font: "400 13px/1.55 var(--font)", color: "#9A9299" }}>
        Saisissez le code unique communiqué par le serveur. Il recevra une invitation à confirmer.
      </div>

      {/* étape 1 : recherche par code */}
      <form action={lookupAction} style={{ padding: "20px 28px 0" }}>
        <label htmlFor="server-code" style={{ display: "block", font: "600 12px var(--font)", color: "#1A1520", marginBottom: 8 }}>Code serveur</label>
        <div style={{ display: "flex", gap: 10 }}>
          <div style={{ flex: 1, height: 52, border: `1.5px solid ${colors.brand}`, borderRadius: 14, display: "flex", alignItems: "center", padding: "0 16px", gap: 11, background: "#FFF9F6" }}>
            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" style={{ stroke: colors.brand }} strokeWidth="1.9"><rect x="3" y="4" width="18" height="16" rx="2.5" /><path d="M8 9h8M8 13h5" /></svg>
            <input
              id="server-code"
              name="code"
              required
              placeholder="SRV-1003"
              autoComplete="off"
              style={{ flex: 1, border: "none", outline: "none", background: "transparent", font: "700 16px var(--font)", color: "#1A1520", letterSpacing: 2, textTransform: "uppercase" }}
            />
          </div>
          <button type="submit" disabled={searching} style={{ padding: "0 18px", height: 52, borderRadius: 14, border: "1px solid #E4DFDA", cursor: searching ? "default" : "pointer", background: "#fff", color: "#5C5560", font: "600 13px var(--font)", opacity: searching ? 0.7 : 1 }}>
            {searching ? "…" : "Rechercher"}
          </button>
        </div>
      </form>

      {lookup.error && (
        <div role="alert" style={{ margin: "16px 28px 0", padding: "11px 14px", borderRadius: 12, background: "#FDECEC", font: "500 12px var(--font)", color: colors.danger }}>
          {lookup.error}
        </div>
      )}

      {/* étape 2 : aperçu + invitation.
          La carte est cliquable → profil complet du serveur (avis, note,
          établissements) avant de décider de l'inviter. */}
      {found && (
        <Link
          href={`/admin/serveurs?serveur=${found.id}`}
          title="Voir le profil complet de ce serveur"
          style={{ margin: "18px 28px 0", background: "#F5F3F1", borderRadius: 16, padding: 16, display: "flex", alignItems: "center", gap: 14, cursor: "pointer" }}
        >
          {found.avatar ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img src={found.avatar} alt={found.name} style={{ width: 52, height: 52, borderRadius: 14, objectFit: "cover" }} />
          ) : (
            <div style={{ width: 52, height: 52, borderRadius: 14, background: "#E7DFD9", display: "flex", alignItems: "center", justifyContent: "center", font: "700 18px var(--font)", color: "#5C5560" }}>
              {found.name.charAt(0)}
            </div>
          )}
          <div style={{ flex: 1 }}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>{found.name}</div>
            <div style={{ display: "flex", alignItems: "center", gap: 5, marginTop: 3 }}>
              <svg width="13" height="13" viewBox="0 0 24 24" fill={colors.star}><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>
              <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>
                {found.rating ? found.rating.toFixed(1) : "—"} · {found.years} an{found.years > 1 ? "s" : ""} d&apos;expérience
              </span>
            </div>
            {!found.verified && (
              <div style={{ font: "600 11px var(--font)", color: colors.amber, marginTop: 3 }}>Identité en attente de vérification Guesto</div>
            )}
            <div style={{ font: "600 11px var(--font)", color: colors.brand, marginTop: 4 }}>Voir le profil ›</div>
          </div>
          <span style={{ display: "flex", alignItems: "center", gap: 5, padding: "5px 11px", borderRadius: 10, background: found.alreadyLinked ? "#FDF0E3" : "#E7F6EC", color: found.alreadyLinked ? colors.amber : "#1F9D5B", font: "600 11px var(--font)", flex: "none" }}>
            {found.alreadyLinked ? "Déjà dans l'équipe" : "Trouvé"}
          </span>
        </Link>
      )}

      {invite.error && (
        <div role="alert" style={{ margin: "14px 28px 0", padding: "11px 14px", borderRadius: 12, background: "#FDECEC", font: "500 12px var(--font)", color: colors.danger }}>
          {invite.error}
        </div>
      )}

      <div style={{ padding: "22px 28px 24px", display: "flex", gap: 12 }}>
        <Link href="/admin/serveurs" style={{ flex: 1, height: 50, borderRadius: 14, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 14px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}>
          Annuler
        </Link>
        <form action={inviteAction} style={{ flex: 1.4, display: "flex" }}>
          <input type="hidden" name="serverId" value={found?.id ?? ""} />
          <button
            type="submit"
            disabled={!canInvite || inviting}
            style={{ flex: 1, height: 50, borderRadius: 14, border: "none", cursor: canInvite && !inviting ? "pointer" : "default", background: canInvite ? colors.brand : "#E7DFD9", color: "#fff", font: "700 14px var(--font)", boxShadow: canInvite ? "0 10px 22px rgba(244,104,46,.3)" : "none", opacity: inviting ? 0.75 : 1 }}
          >
            {inviting ? "Envoi…" : "Envoyer l'invitation"}
          </button>
        </form>
      </div>
    </div>
  );
}
