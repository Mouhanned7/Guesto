"use client";

import { useActionState, useState } from "react";
import {
  updateAccountCredentials,
  deleteAccount,
  type AccountState,
} from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";
const EMPTY: AccountState = {};

/**
 * Gestion des identifiants d'UN compte (restaurant owner ou serveur) par le
 * superadmin : changer l'e-mail, réinitialiser le mot de passe, supprimer.
 * Repliable pour ne pas alourdir la liste.
 */
export default function AccountCredentials({
  userId,
  email,
  kind,
  label,
}: {
  userId: string;
  email: string;
  kind: "restaurant" | "server";
  label: string;
}) {
  const [open, setOpen] = useState(false);
  const [cred, credAction, credPending] = useActionState(updateAccountCredentials, EMPTY);
  const [del, delAction, delPending] = useActionState(deleteAccount, EMPTY);

  const input: React.CSSProperties = {
    width: "100%",
    height: 38,
    borderRadius: 10,
    border: "1px solid #E4DFDA",
    padding: "0 12px",
    font: "500 13px var(--font)",
    background: "#fff",
    color: "#1A1520",
  };

  return (
    <div style={{ marginTop: 12 }}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ font: "600 12px var(--font)", color: ACCENT, background: "none", padding: 0 }}
      >
        {open ? "Masquer l'accès ▲" : "Gérer l'accès (e-mail / mot de passe) ▾"}
      </button>

      {open && (
        <div style={{ marginTop: 12, padding: 14, borderRadius: 12, background: "#F7F4FA", display: "flex", flexDirection: "column", gap: 10 }}>
          <form action={credAction} style={{ display: "flex", flexDirection: "column", gap: 8 }}>
            <input type="hidden" name="userId" value={userId} />
            <input style={input} type="email" name="email" defaultValue="" placeholder={`Nouvel e-mail (actuel : ${email})`} autoComplete="off" />
            <input style={input} type="text" name="password" defaultValue="" placeholder="Nouveau mot de passe (min. 6)" autoComplete="off" />
            <button
              type="submit"
              disabled={credPending}
              style={{ height: 40, borderRadius: 10, border: "none", cursor: "pointer", background: ACCENT, color: "#fff", font: "700 13px var(--font)", opacity: credPending ? 0.6 : 1 }}
            >
              {credPending ? "Enregistrement…" : "Mettre à jour les identifiants"}
            </button>
            {cred.error && <div style={{ font: "500 12px var(--font)", color: "#D64545" }}>{cred.error}</div>}
            {cred.ok && <div style={{ font: "600 12px var(--font)", color: "#1F9D5B" }}>{cred.ok}</div>}
          </form>

          <form action={delAction} style={{ marginTop: 2 }}>
            <input type="hidden" name="userId" value={userId} />
            <input type="hidden" name="kind" value={kind} />
            <button
              type="submit"
              disabled={delPending}
              onClick={(e) => {
                if (
                  !window.confirm(
                    kind === "restaurant"
                      ? `Supprimer définitivement le restaurant « ${label} », son compte et toutes ses données (tables, menu, commandes) ?`
                      : `Supprimer définitivement le compte serveur « ${label} » ?`,
                  )
                )
                  e.preventDefault();
              }}
              style={{ width: "100%", height: 38, borderRadius: 10, border: "1px solid #D6454544", cursor: "pointer", background: "#fff", color: "#D64545", font: "600 12px var(--font)", opacity: delPending ? 0.6 : 1 }}
            >
              {delPending ? "Suppression…" : "Supprimer ce compte"}
            </button>
            {del.error && <div style={{ font: "500 12px var(--font)", color: "#D64545", marginTop: 6 }}>{del.error}</div>}
          </form>
        </div>
      )}
    </div>
  );
}
