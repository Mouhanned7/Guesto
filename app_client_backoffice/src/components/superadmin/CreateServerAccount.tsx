"use client";

import { useActionState, useState } from "react";
import { createServerAccount, type AccountState } from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";
const EMPTY: AccountState = {};

const input: React.CSSProperties = {
  width: "100%",
  height: 42,
  borderRadius: 11,
  border: "1px solid #E4DFDA",
  padding: "0 13px",
  font: "500 13px var(--font)",
  background: "#fff",
  color: "#1A1520",
};
const label: React.CSSProperties = { font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".04em", marginBottom: 6, display: "block" };

/** Création d'un compte serveur (e-mail + mot de passe), déjà vérifié. */
export default function CreateServerAccount() {
  const [open, setOpen] = useState(false);
  const [state, action, pending] = useActionState(createServerAccount, EMPTY);

  return (
    <div style={{ margin: "18px 0 4px" }}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ height: 42, padding: "0 18px", borderRadius: 12, background: open ? "#F5EEF9" : ACCENT, color: open ? ACCENT : "#fff", font: "700 13px var(--font)", cursor: "pointer" }}
      >
        {open ? "Fermer" : "＋ Nouveau compte serveur"}
      </button>

      {open && (
        <form
          action={action}
          key={state.ok}
          style={{ marginTop: 14, padding: 20, borderRadius: 16, background: "#fff", boxShadow: "0 8px 24px rgba(23,19,28,.05)", display: "grid", gridTemplateColumns: "repeat(2,1fr)", gap: 14 }}
        >
          <div>
            <span style={label}>NOM DU SERVEUR *</span>
            <input style={input} name="fullName" required placeholder="Sami Trabelsi" />
          </div>
          <div>
            <span style={label}>ANNÉES D&apos;EXPÉRIENCE</span>
            <input style={input} type="number" name="years" min={0} max={60} defaultValue={0} />
          </div>
          <div>
            <span style={label}>E-MAIL DE CONNEXION *</span>
            <input style={input} type="email" name="email" required placeholder="serveur@guesto-service.com" autoComplete="off" />
          </div>
          <div>
            <span style={label}>MOT DE PASSE * (min. 6)</span>
            <input style={input} type="text" name="password" required placeholder="mot de passe initial" autoComplete="off" />
          </div>

          <div style={{ gridColumn: "1 / -1", display: "flex", alignItems: "center", gap: 14, flexWrap: "wrap" }}>
            <button
              type="submit"
              disabled={pending}
              style={{ height: 44, padding: "0 22px", borderRadius: 12, border: "none", cursor: "pointer", background: ACCENT, color: "#fff", font: "700 13px var(--font)", opacity: pending ? 0.6 : 1 }}
            >
              {pending ? "Création…" : "Créer le compte serveur"}
            </button>
            {state.error && <span style={{ font: "500 13px var(--font)", color: "#D64545" }}>{state.error}</span>}
            {state.ok && <span style={{ font: "600 13px var(--font)", color: "#1F9D5B" }}>{state.ok}</span>}
          </div>
        </form>
      )}
    </div>
  );
}
