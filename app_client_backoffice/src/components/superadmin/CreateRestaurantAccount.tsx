"use client";

import { useActionState, useState } from "react";
import { createRestaurantAccount, type AccountState } from "@/lib/superadmin-actions";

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

/** Création d'un compte propriétaire (accès back-office) + son restaurant. */
export default function CreateRestaurantAccount() {
  const [open, setOpen] = useState(false);
  const [details, setDetails] = useState(false);
  const [state, action, pending] = useActionState(createRestaurantAccount, EMPTY);

  return (
    <div style={{ margin: "18px 0 4px" }}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ height: 42, padding: "0 18px", borderRadius: 12, background: open ? "#F5EEF9" : ACCENT, color: open ? ACCENT : "#fff", font: "700 13px var(--font)", cursor: "pointer" }}
      >
        {open ? "Fermer" : "＋ Nouveau compte restaurant"}
      </button>

      {open && (
        <form
          action={action}
          key={state.ok /* reset les champs après un succès */}
          style={{ marginTop: 14, padding: 20, borderRadius: 16, background: "#fff", boxShadow: "0 8px 24px rgba(23,19,28,.05)", display: "grid", gridTemplateColumns: "repeat(2,1fr)", gap: 14 }}
        >
          {/* Seuls ces deux champs sont nécessaires : le reste prend une valeur
              par défaut, que l'owner ajustera à sa première connexion. */}
          <div>
            <span style={label}>E-MAIL DE CONNEXION *</span>
            <input style={input} type="email" name="email" required placeholder="owner@restaurant.tn" autoComplete="off" />
          </div>
          <div>
            <span style={label}>MOT DE PASSE * (min. 6)</span>
            <input style={input} type="text" name="password" required placeholder="mot de passe initial" autoComplete="off" />
          </div>

          <div style={{ gridColumn: "1 / -1" }}>
            <button
              type="button"
              onClick={() => setDetails((d) => !d)}
              style={{ background: "none", padding: 0, cursor: "pointer", color: ACCENT, font: "600 12px var(--font)" }}
            >
              {details ? "Masquer les détails ▲" : "Renseigner le nom, la ville… (optionnel) ▾"}
            </button>
          </div>

          {details && (
            <>
              <div>
                <span style={label}>NOM DU RESTAURANT</span>
                <input style={input} name="name" placeholder="auto d'après l'e-mail" />
              </div>
              <div>
                <span style={label}>VILLE</span>
                <input style={input} name="city" placeholder="Tunis" />
              </div>
              <div>
                <span style={label}>NOM DU PROPRIÉTAIRE</span>
                <input style={input} name="ownerName" placeholder="Amine Ben Ali" />
              </div>
              <div>
                <span style={label}>SLUG (URL)</span>
                <input style={input} name="slug" placeholder="auto d'après le nom" />
              </div>
            </>
          )}

          <div style={{ gridColumn: "1 / -1", display: "flex", alignItems: "center", gap: 14, flexWrap: "wrap" }}>
            <button
              type="submit"
              disabled={pending}
              style={{ height: 44, padding: "0 22px", borderRadius: 12, border: "none", cursor: "pointer", background: ACCENT, color: "#fff", font: "700 13px var(--font)", opacity: pending ? 0.6 : 1 }}
            >
              {pending ? "Création…" : "Créer le compte restaurant"}
            </button>
            {state.error && <span style={{ font: "500 13px var(--font)", color: "#D64545" }}>{state.error}</span>}
            {state.ok && <span style={{ font: "600 13px var(--font)", color: "#1F9D5B" }}>{state.ok}</span>}
          </div>
        </form>
      )}
    </div>
  );
}
