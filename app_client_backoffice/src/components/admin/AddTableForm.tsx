"use client";

import { useActionState, useEffect, useState } from "react";
import { colors } from "@/lib/theme";
import { createTable, createTableSeries, type ActionState } from "@/lib/admin-actions";

const input: React.CSSProperties = {
  width: "100%",
  height: 48,
  border: "1px solid #E4DFDA",
  borderRadius: 13,
  padding: "0 14px",
  font: "500 14px var(--font)",
  color: "#1A1520",
  outline: "none",
  boxSizing: "border-box",
  background: "#fff",
};
const fieldLabel: React.CSSProperties = {
  display: "block",
  font: "600 12px var(--font)",
  color: "#1A1520",
  margin: "14px 0 7px",
};

/**
 * Création de table(s) : le QR (qr_token) est généré automatiquement côté
 * base. Deux modes — une table, ou une série « T1 → T6 » d'un coup.
 * `variant` : bouton d'entête ou tuile pointillée du plan de salle.
 */
export default function AddTableForm({ variant }: { variant: "button" | "tile" }) {
  const [open, setOpen] = useState(false);
  const [mode, setMode] = useState<"one" | "series">("one");
  const [state, formAction, pending] = useActionState<ActionState, FormData>(createTable, {});
  const [seriesState, seriesAction, seriesPending] = useActionState<ActionState, FormData>(
    createTableSeries,
    {},
  );

  useEffect(() => {
    if (state.success || seriesState.success) setOpen(false);
  }, [state.success, seriesState.success]);

  const trigger =
    variant === "button" ? (
      <button
        onClick={() => setOpen(true)}
        style={{ display: "flex", alignItems: "center", gap: 9, padding: "0 18px", height: 44, borderRadius: 13, border: "none", cursor: "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
      >
        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
        Ajouter des tables
      </button>
    ) : (
      <button
        onClick={() => setOpen(true)}
        style={{ border: "2px dashed #D8D1CB", background: "transparent", cursor: "pointer", borderRadius: 18, height: 150, width: "100%", display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9 }}
      >
        <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
        </div>
        <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Nouvelle table + QR</span>
      </button>
    );

  const tab = (active: boolean): React.CSSProperties => ({
    flex: 1,
    height: 40,
    borderRadius: 11,
    border: "none",
    cursor: "pointer",
    background: active ? "#17131C" : "transparent",
    color: active ? "#fff" : "#5C5560",
    font: "600 13px var(--font)",
  });

  const error = mode === "one" ? state.error : seriesState.error;

  return (
    <>
      {trigger}
      {open && (
        <div style={{ position: "fixed", inset: 0, background: "rgba(23,19,28,.32)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 70 }}>
          <div style={{ width: 380, maxWidth: "92vw", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, fontFamily: "var(--font)" }}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
              <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>Nouvelles tables</div>
              <button onClick={() => setOpen(false)} aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, border: "none", cursor: "pointer", background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
              </button>
            </div>
            <div style={{ font: "400 13px/1.55 var(--font)", color: "#9A9299", marginTop: 6 }}>
              Le QR code unique de chaque table est généré automatiquement.
            </div>

            {/* mode : une table / série */}
            <div style={{ display: "flex", gap: 6, padding: 5, borderRadius: 13, background: "#F5F3F1", marginTop: 16 }}>
              <button type="button" onClick={() => setMode("one")} style={tab(mode === "one")}>Une table</button>
              <button type="button" onClick={() => setMode("series")} style={tab(mode === "series")}>Série (T1 → T6)</button>
            </div>

            {mode === "one" ? (
              <form action={formAction} style={{ marginTop: 8 }}>
                <label htmlFor="table-label" style={fieldLabel}>Nom de la table</label>
                <input id="table-label" name="label" required placeholder="T7" style={input} />

                <label htmlFor="table-seats" style={fieldLabel}>Nombre de places</label>
                <input id="table-seats" name="seats" type="number" min={1} max={20} defaultValue={2} required style={input} />

                {error && (
                  <div role="alert" style={{ marginTop: 14, padding: "10px 13px", borderRadius: 11, background: "#FDECEC", font: "500 12px var(--font)", color: colors.danger }}>
                    {error}
                  </div>
                )}

                <button
                  type="submit"
                  disabled={pending}
                  style={{ width: "100%", height: 48, marginTop: 18, borderRadius: 13, border: "none", cursor: pending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)", opacity: pending ? 0.75 : 1 }}
                >
                  {pending ? "Création…" : "Créer la table + QR"}
                </button>
              </form>
            ) : (
              <form action={seriesAction} style={{ marginTop: 8 }}>
                <div style={{ display: "flex", gap: 10 }}>
                  <div style={{ flex: 0.8 }}>
                    <label htmlFor="serie-prefix" style={fieldLabel}>Préfixe</label>
                    <input id="serie-prefix" name="prefix" defaultValue="T" maxLength={6} style={input} />
                  </div>
                  <div style={{ flex: 1 }}>
                    <label htmlFor="serie-from" style={fieldLabel}>De</label>
                    <input id="serie-from" name="from" type="number" min={1} defaultValue={1} required style={input} />
                  </div>
                  <div style={{ flex: 1 }}>
                    <label htmlFor="serie-to" style={fieldLabel}>À</label>
                    <input id="serie-to" name="to" type="number" min={1} defaultValue={6} required style={input} />
                  </div>
                </div>

                <label htmlFor="serie-seats" style={fieldLabel}>Places par table</label>
                <input id="serie-seats" name="seats" type="number" min={1} max={20} defaultValue={2} required style={input} />

                <div style={{ font: "400 12px/1.5 var(--font)", color: "#9A9299", marginTop: 10 }}>
                  Les tables déjà existantes de la plage sont conservées telles quelles.
                </div>

                {error && (
                  <div role="alert" style={{ marginTop: 14, padding: "10px 13px", borderRadius: 11, background: "#FDECEC", font: "500 12px var(--font)", color: colors.danger }}>
                    {error}
                  </div>
                )}

                <button
                  type="submit"
                  disabled={seriesPending}
                  style={{ width: "100%", height: 48, marginTop: 18, borderRadius: 13, border: "none", cursor: seriesPending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)", opacity: seriesPending ? 0.75 : 1 }}
                >
                  {seriesPending ? "Création…" : "Créer la série + QR"}
                </button>
              </form>
            )}
          </div>
        </div>
      )}
    </>
  );
}
