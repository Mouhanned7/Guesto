"use client";

import { useActionState } from "react";
import { saveIdentiteFiscale, type ActionState } from "@/lib/admin-actions";
import type { IdentiteFiscale as Identite } from "@/data/admin";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Mentions fiscales du restaurant — ce qui rend un ticket valable.
 *
 * Sans matricule fiscal ni ventilation de TVA, le ticket Guesto n'est pas un
 * justificatif : le client ne peut pas le présenter, et le restaurant ne peut
 * pas le comptabiliser. C'est le seul réglage de cette page qui a une portée
 * légale — les autres relèvent de l'apparence ou de l'exploitation.
 *
 * Le taux par défaut est ici, et non en dur dans le code : la Tunisie applique
 * 7, 13 et 19 %, et celui qui s'applique dépend du classement de
 * l'établissement. Un produit peut le surcharger depuis sa fiche.
 */
const champ: React.CSSProperties = {
  width: "100%",
  height: 44,
  border: "1px solid #E4DFDA",
  borderRadius: 12,
  padding: "0 13px",
  font: "500 14px var(--font)",
  color: "#1A1520",
  background: "#fff",
};

const etiquette: React.CSSProperties = {
  display: "block",
  font: "600 12px var(--font)",
  color: "#5C5560",
  margin: "14px 0 6px",
};

export default function IdentiteFiscale({ initial }: { initial: Identite }) {
  const [etat, action] = useActionState<ActionState, FormData>(saveIdentiteFiscale, {});

  return (
    <form
      action={action}
      style={{
        background: "#fff",
        borderRadius: 18,
        border: "1px solid #ECE8E4",
        padding: 22,
        marginBottom: 20,
      }}
    >
      <div style={{ font: "700 13px var(--font)", color: "#1A1520", letterSpacing: ".03em" }}>
        IDENTITÉ FISCALE
      </div>
      <div style={{ font: "500 12.5px/1.7 var(--font)", color: "#5C5560", margin: "8px 0 4px" }}>
        Ces informations s&apos;impriment en pied de chaque ticket. Sans le
        matricule fiscal, le ticket n&apos;est pas un justificatif que votre
        client peut présenter.
      </div>

      {!initial.disponible && (
        <div style={{ marginTop: 12, padding: "11px 14px", borderRadius: 12, background: "#FDF0E3", color: "#8A5A1F", font: "600 12.5px/1.6 var(--font)" }}>
          La TVA n&apos;est pas encore activée sur votre base. Exécutez le patch{" "}
          <b>supabase/tva.sql</b>, puis revenez : rien ne sera enregistré d&apos;ici là.
        </div>
      )}

      <label htmlFor="mf" style={etiquette}>
        Matricule fiscal
      </label>
      <input
        id="mf"
        name="matriculeFiscal"
        defaultValue={initial.matriculeFiscal}
        placeholder="1234567/A/M/000"
        style={champ}
      />

      <label htmlFor="rs" style={etiquette}>
        Raison sociale{" "}
        <span style={{ fontWeight: 500, color: "#9A9299" }}>
          — si elle diffère du nom affiché aux clients
        </span>
      </label>
      <input
        id="rs"
        name="raisonSociale"
        defaultValue={initial.raisonSociale}
        placeholder="SARL Le Canari"
        style={champ}
      />

      <label htmlFor="af" style={etiquette}>
        Adresse fiscale
      </label>
      <input
        id="af"
        name="adresseFiscale"
        defaultValue={initial.adresseFiscale}
        placeholder="12 avenue Habib Bourguiba, Tunis"
        style={champ}
      />

      <label htmlFor="tva" style={etiquette}>
        Taux de TVA par défaut (%)
      </label>
      <input
        id="tva"
        name="tvaTauxDefaut"
        inputMode="decimal"
        defaultValue={String(initial.tvaTauxDefaut)}
        placeholder="19"
        style={{ ...champ, maxWidth: 160 }}
      />
      <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginTop: 6 }}>
        Il s&apos;applique à tous les plats qui n&apos;ont pas leur propre taux.
        Un plat peut le surcharger depuis sa fiche — une eau minérale et un plat
        cuisiné ne relèvent pas forcément du même taux.
      </div>

      <div style={{ display: "flex", alignItems: "center", gap: 14, marginTop: 18, flexWrap: "wrap" }}>
        <SubmitButton
          pendingLabel="Enregistrement…"
          style={{ height: 44, padding: "0 20px", borderRadius: 12, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)", cursor: "pointer" }}
        >
          Enregistrer
        </SubmitButton>
        {etat.error && (
          <span style={{ font: "600 12.5px var(--font)", color: "#B23B3B" }}>{etat.error}</span>
        )}
        {etat.success && (
          <span style={{ font: "600 12.5px var(--font)", color: "#1F7A4C" }}>{etat.success}</span>
        )}
      </div>
    </form>
  );
}
