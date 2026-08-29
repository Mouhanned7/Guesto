"use client";

import { useActionState, useState } from "react";
import { saveOrderWorkflow, type ActionState } from "@/lib/admin-actions";
import type { OrderWorkflow } from "@/data/admin";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Parcours de commande du restaurant : les six étapes, ou moins.
 *
 * Trois d'entre elles ne conviennent pas à tout le monde — un comptoir sans
 * service en salle n'a personne pour confirmer, un bar où la boisson part en
 * trente secondes n'a que faire d'un ticket à suivre ni d'un statut « Prête ».
 * Elles se retirent ici, et disparaissent alors de la caisse comme de l'app
 * serveur.
 *
 * Les trois interrupteurs sont indépendants : huit parcours possibles, du
 * complet au minimal (le convive envoie, la caisse encaisse).
 *
 * Le schéma se met à jour AVANT l'enregistrement (état local) : on voit ce
 * qu'on obtient au moment de décocher, pas après un aller-retour serveur.
 * C'est un réglage qui change le travail en salle — il ne se règle pas à
 * l'aveugle.
 */
const CARD: React.CSSProperties = {
  background: "#fff",
  borderRadius: 18,
  padding: 22,
  boxShadow: "0 8px 24px rgba(23,19,28,.05)",
  marginTop: 20,
};

/** Une étape du parcours, telle qu'elle apparaît dans le schéma. */
type Etape = {
  cle: string;
  titre: string;
  qui: string;
  option?: "confirmation" | "preparing" | "ready";
};

const ETAPES: Etape[] = [
  { cle: "envoi", titre: "Envoyée", qui: "le client, depuis son téléphone" },
  { cle: "confirmation", titre: "Confirmée", qui: "le serveur, en salle", option: "confirmation" },
  { cle: "preparation", titre: "En préparation", qui: "la caisse", option: "preparing" },
  { cle: "prete", titre: "Prête", qui: "la caisse ou le serveur", option: "ready" },
  { cle: "paiement", titre: "Payée", qui: "la caisse, à l'encaissement" },
];

export default function OrderWorkflowCard({ initial }: { initial: OrderWorkflow }) {
  const [state, action] = useActionState<ActionState, FormData>(saveOrderWorkflow, {});
  const [skipConfirmation, setSkipConfirmation] = useState(initial.skipConfirmation);
  const [skipPreparing, setSkipPreparing] = useState(initial.skipPreparing);
  const [skipReady, setSkipReady] = useState(initial.skipReady);

  const retiree = (e: Etape) =>
    (e.option === "confirmation" && skipConfirmation) ||
    (e.option === "preparing" && skipPreparing) ||
    (e.option === "ready" && skipReady);

  return (
    <div style={CARD}>
      <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Parcours de commande</div>
      <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
        Les étapes que votre établissement tient réellement. Une étape retirée
        disparaît de la caisse et de l&apos;app serveur ; la commande la franchit
        toute seule, et rien n&apos;est perdu dans l&apos;historique.
      </div>

      {/* Le schéma — ce que la salle fera concrètement. */}
      <div style={{ display: "flex", alignItems: "stretch", gap: 8, marginTop: 18, flexWrap: "wrap" }}>
        {ETAPES.map((e, i) => {
          const off = retiree(e);
          return (
            <div key={e.cle} style={{ display: "flex", alignItems: "center", gap: 8, flex: "1 1 130px", minWidth: 0 }}>
              <div
                style={{
                  flex: 1,
                  minWidth: 0,
                  padding: "10px 12px",
                  borderRadius: 13,
                  background: off ? "#F7F5F3" : "#FCEAE2",
                  border: off ? "1px dashed #DCD5CE" : "1px solid transparent",
                  opacity: off ? 0.7 : 1,
                }}
              >
                <div
                  style={{
                    font: "700 12.5px var(--font)",
                    color: off ? "#9A9299" : colors.brand,
                    textDecoration: off ? "line-through" : "none",
                    overflow: "hidden",
                    textOverflow: "ellipsis",
                    whiteSpace: "nowrap",
                  }}
                >
                  {e.titre}
                </div>
                <div style={{ font: "500 10.5px/1.4 var(--font)", color: "#9A9299", marginTop: 2 }}>
                  {off ? "franchie automatiquement" : e.qui}
                </div>
              </div>
              {i < ETAPES.length - 1 && (
                <span aria-hidden style={{ flex: "none", color: "#CFC7C0", font: "700 13px var(--font)" }}>
                  ›
                </span>
              )}
            </div>
          );
        })}
      </div>

      <form action={action} style={{ marginTop: 20 }}>
        <Option
          name="skipConfirmation"
          checked={skipConfirmation}
          onChange={setSkipConfirmation}
          titre="Retirer la confirmation du serveur"
          detail="L'envoi du client part directement en cuisine. Utile sans service en salle — mais plus personne ne relit la commande avant qu'elle ne soit lancée."
        />
        <Option
          name="skipPreparing"
          checked={skipPreparing}
          onChange={setSkipPreparing}
          titre="Retirer l'étape « En préparation »"
          detail="La commande confirmée passe directement à l'étape suivante encore active. Utile là où le plat part en trente secondes et où personne n'a le temps de suivre un ticket."
        />
        <Option
          name="skipReady"
          checked={skipReady}
          onChange={setSkipReady}
          titre="Retirer l'étape « Prête »"
          detail="Après « En préparation », on encaisse directement. Le bouton « Marquer prête » disparaît de la caisse et de l'app serveur."
        />

        <div style={{ display: "flex", alignItems: "center", gap: 12, marginTop: 18, flexWrap: "wrap" }}>
          <SubmitButton
            pendingLabel="Enregistrement…"
            style={{ height: 46, padding: "0 22px", borderRadius: 13, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)" }}
          >
            Enregistrer le parcours
          </SubmitButton>

          {state.error && (
            <span role="alert" style={{ font: "500 12.5px/1.5 var(--font)", color: colors.danger }}>
              {state.error}
            </span>
          )}
          {state.success && (
            <span style={{ font: "600 12.5px var(--font)", color: colors.success }}>{state.success}</span>
          )}
        </div>
      </form>
    </div>
  );
}

/** Une case à cocher lisible : intitulé, conséquence, et ce qu'on y perd. */
function Option({
  name,
  checked,
  onChange,
  titre,
  detail,
}: {
  name: string;
  checked: boolean;
  onChange: (v: boolean) => void;
  titre: string;
  detail: string;
}) {
  return (
    <label
      htmlFor={`wf-${name}`}
      style={{
        display: "flex",
        alignItems: "flex-start",
        gap: 12,
        padding: "13px 15px",
        borderRadius: 14,
        background: checked ? "#FCEAE2" : "#FAF8F6",
        border: `1px solid ${checked ? "#F3D3C2" : "transparent"}`,
        cursor: "pointer",
        marginBottom: 10,
      }}
    >
      <input
        id={`wf-${name}`}
        name={name}
        type="checkbox"
        checked={checked}
        onChange={(e) => onChange(e.target.checked)}
        style={{ width: 18, height: 18, marginTop: 1, accentColor: colors.brand, flex: "none", cursor: "pointer" }}
      />
      <span style={{ minWidth: 0 }}>
        <span style={{ display: "block", font: "600 13px var(--font)", color: "#1A1520" }}>{titre}</span>
        <span style={{ display: "block", font: "500 12px/1.6 var(--font)", color: "#9A9299", marginTop: 3 }}>
          {detail}
        </span>
      </span>
    </label>
  );
}
