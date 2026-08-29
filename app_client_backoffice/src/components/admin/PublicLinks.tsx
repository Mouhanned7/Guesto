"use client";

import { useActionState } from "react";
import { savePublicLinks, type ActionState } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Liens publics du restaurant — Google Maps, Instagram, Facebook.
 *
 * Ils sont proposés au client APRÈS son paiement, sur l'écran de notation :
 * c'est le moment où il est le plus disposé à laisser un avis ou à suivre le
 * compte. Jusqu'ici, seule l'équipe Guesto pouvait les renseigner.
 *
 * L'owner peut désormais les poser lui-même, mais UNE SEULE FOIS par lien :
 * une fois enregistré, le champ passe en lecture seule. Ces adresses partent
 * chez les clients — elles ne se corrigent pas en plein service.
 */
const FIELDS = [
  {
    name: "googleMapsUrl",
    label: "Google Maps",
    hint: "La fiche de votre établissement — c'est là que le client laisse son avis.",
    placeholder: "https://maps.app.goo.gl/…",
  },
  {
    name: "instagramUrl",
    label: "Instagram",
    hint: "Votre compte, pour transformer un client satisfait en abonné.",
    placeholder: "https://instagram.com/…",
  },
  {
    name: "facebookUrl",
    label: "Facebook",
    hint: "Votre page publique.",
    placeholder: "https://facebook.com/…",
  },
] as const;

const input: React.CSSProperties = {
  width: "100%",
  height: 46,
  border: "1px solid #E4DFDA",
  borderRadius: 13,
  padding: "0 14px",
  font: "500 13.5px var(--font)",
  color: "#1A1520",
  outline: "none",
  boxSizing: "border-box",
  background: "#fff",
};

export default function PublicLinks({
  initial,
}: {
  initial: { googleMapsUrl: string; instagramUrl: string; facebookUrl: string };
}) {
  const [state, action] = useActionState<ActionState, FormData>(savePublicLinks, {});
  const values: Record<string, string> = { ...initial };
  const allSet = FIELDS.every((f) => values[f.name]);

  return (
    <div style={{ background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)", marginTop: 20 }}>
      <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Liens publics</div>
      <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
        Proposés au client juste après son paiement, sur l&apos;écran de notation.
        {allSet
          ? " Ils sont posés — contactez l'équipe Guesto pour les modifier."
          : " Vous pouvez les renseigner une fois ; ensuite, seule l'équipe Guesto peut les corriger."}
      </div>

      <form action={action} style={{ marginTop: 16 }}>
        {FIELDS.map((f) => {
          const locked = Boolean(values[f.name]);
          return (
            <div key={f.name} style={{ marginBottom: 14 }}>
              <label htmlFor={`pl-${f.name}`} style={{ display: "block", font: "600 12px var(--font)", color: "#1A1520", marginBottom: 6 }}>
                {f.label}
                {locked && (
                  <span style={{ font: "600 11px var(--font)", color: colors.success, marginLeft: 8 }}>
                    · enregistré
                  </span>
                )}
              </label>
              <input
                id={`pl-${f.name}`}
                name={f.name}
                type="url"
                defaultValue={values[f.name]}
                readOnly={locked}
                placeholder={f.placeholder}
                style={{
                  ...input,
                  background: locked ? "#F7F5F3" : "#fff",
                  color: locked ? "#5C5560" : "#1A1520",
                }}
              />
              <div style={{ font: "400 11.5px/1.5 var(--font)", color: "#9A9299", marginTop: 4 }}>
                {f.hint}
              </div>
            </div>
          );
        })}

        {!allSet && (
          <SubmitButton
            pendingLabel="Enregistrement…"
            style={{ height: 46, padding: "0 22px", borderRadius: 13, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)" }}
          >
            Enregistrer les liens
          </SubmitButton>
        )}

        {state.error && (
          <div role="alert" style={{ font: "500 12.5px var(--font)", color: colors.danger, marginTop: 10 }}>
            {state.error}
          </div>
        )}
        {state.success && (
          <div style={{ font: "600 12.5px var(--font)", color: colors.success, marginTop: 10 }}>
            {state.success}
          </div>
        )}
      </form>
    </div>
  );
}
