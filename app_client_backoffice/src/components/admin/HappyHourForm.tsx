"use client";

import { useActionState } from "react";
import { creerHappyHour, type ActionState } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Créer une plage de happy hour.
 *
 * ── Aucun jour coché = TOUS les jours ─────────────────────────────────────
 * C'est la convention de tout le schéma (`category_ids`, `assigned_tables`,
 * `jours`) : un tableau vide ne restreint rien. Le cas le plus fréquent est
 * donc celui qui demande le moins de gestes — on ne coche que pour limiter.
 */

const JOURS: [number, string][] = [
  [1, "Lun"],
  [2, "Mar"],
  [3, "Mer"],
  [4, "Jeu"],
  [5, "Ven"],
  [6, "Sam"],
  // Dimanche en dernier à l'affichage, mais 0 en base : c'est la valeur de
  // `extract(dow …)`, et la fonction SQL compare à elle.
  [0, "Dim"],
];

const champ: React.CSSProperties = {
  height: 44,
  borderRadius: 12,
  border: "1px solid #E4DFDA",
  background: "#fff",
  padding: "0 12px",
  font: "600 13px var(--font)",
  color: "#1A1520",
  minWidth: 0,
};

export default function HappyHourForm() {
  const [etat, action] = useActionState<ActionState, FormData>(creerHappyHour, {});

  return (
    <form
      action={action}
      style={{ marginTop: 18, padding: "20px 22px", borderRadius: 18, background: "#fff", boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}
    >
      <div style={{ font: "700 14px var(--font)", color: "#1A1520", marginBottom: 14 }}>
        Nouvelle plage
      </div>

      <div style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
        <input
          name="nom"
          required
          placeholder="Happy hour terrasse"
          aria-label="Nom de la plage"
          style={{ ...champ, flex: 2, minWidth: 190 }}
        />
        <label style={{ display: "flex", alignItems: "center", gap: 7, font: "500 12px var(--font)", color: "#9A9299" }}>
          de
          <input name="debut" type="time" required defaultValue="17:00" aria-label="Heure de début" style={{ ...champ, width: 122 }} />
        </label>
        <label style={{ display: "flex", alignItems: "center", gap: 7, font: "500 12px var(--font)", color: "#9A9299" }}>
          à
          <input name="fin" type="time" required defaultValue="19:00" aria-label="Heure de fin" style={{ ...champ, width: 122 }} />
        </label>
        <label style={{ display: "flex", alignItems: "center", gap: 7, font: "500 12px var(--font)", color: "#9A9299" }}>
          remise
          <input
            name="remise"
            inputMode="decimal"
            required
            defaultValue="20"
            aria-label="Remise en pourcentage"
            style={{ ...champ, width: 82, textAlign: "center" }}
          />
          %
        </label>
      </div>

      <div style={{ marginTop: 14, font: "700 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em" }}>
        JOURS — AUCUN COCHÉ = TOUS LES JOURS
      </div>
      <div style={{ display: "flex", gap: 7, flexWrap: "wrap", marginTop: 8 }}>
        {JOURS.map(([n, libelle]) => (
          <label
            key={n}
            style={{ display: "inline-flex", alignItems: "center", gap: 6, padding: "8px 12px", borderRadius: 11, background: "#F9F7F5", font: "600 12px var(--font)", color: "#5C5560", cursor: "pointer" }}
          >
            <input type="checkbox" name="jours" value={n} />
            {libelle}
          </label>
        ))}
      </div>

      <div style={{ marginTop: 14, font: "500 11.5px/1.6 var(--font)", color: "#9A9299" }}>
        Une plage peut franchir minuit : <b>22:00 → 02:00</b> couvre la nuit.
      </div>

      {(etat.error || etat.success) && (
        <div style={{ marginTop: 10, font: "600 12.5px var(--font)", color: etat.error ? "#B23B3B" : "#1F7A4C" }}>
          {etat.error ?? etat.success}
        </div>
      )}

      <SubmitButton
        pendingLabel="Création…"
        style={{ marginTop: 14, height: 44, padding: "0 22px", borderRadius: 13, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)", cursor: "pointer", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
      >
        Créer la plage
      </SubmitButton>
    </form>
  );
}
