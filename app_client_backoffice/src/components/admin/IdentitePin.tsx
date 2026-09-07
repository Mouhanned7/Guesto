"use client";

import { useActionState, useEffect, useState } from "react";
import { identifierParPin, type IdentiteState } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * « Qui est à la caisse ? » — identification par code à quatre chiffres.
 *
 * La caisse est connectée avec le compte du PROPRIÉTAIRE : sans cette
 * identification, un serveur qui annule une ligne à 22 h apparaît comme le
 * patron dans le journal. Le PIN n'ouvre aucun accès — la RLS reste seule à
 * autoriser — il ATTRIBUE l'acte à une personne.
 *
 * ── Pourquoi `sessionStorage` et pas un cookie ─────────────────────────────
 * L'identité vaut pour l'ONGLET et jusqu'à sa fermeture. Un cookie survivrait
 * à la fermeture de la caisse et attribuerait au serveur du soir les actes du
 * lendemain matin. Une identification de caisse doit expirer d'elle-même.
 */

const CLE = "guesto_caisse_identite";

export interface Identite {
  serverId: string;
  nom: string;
}

/** L'identité en cours sur cet onglet, ou `null`. */
export function identiteCourante(): Identite | null {
  if (typeof window === "undefined") return null;
  try {
    const brut = sessionStorage.getItem(CLE);
    return brut ? (JSON.parse(brut) as Identite) : null;
  } catch {
    return null;
  }
}

export function oublierIdentite() {
  try {
    sessionStorage.removeItem(CLE);
  } catch {
    /* stockage refusé : on repartira de zéro, c'est acceptable */
  }
}

export default function IdentitePin() {
  const [identite, setIdentite] = useState<Identite | null>(null);
  const [ouvert, setOuvert] = useState(false);
  const [etat, action] = useActionState<IdentiteState, FormData>(identifierParPin, {});

  useEffect(() => {
    setIdentite(identiteCourante());
  }, []);

  // Identification réussie : on la retient pour cet onglet.
  useEffect(() => {
    if (!etat.serverId || !etat.nom) return;
    const nouvelle = { serverId: etat.serverId, nom: etat.nom };
    try {
      sessionStorage.setItem(CLE, JSON.stringify(nouvelle));
    } catch {
      /* stockage refusé — l'identité vaudra pour ce seul geste */
    }
    setIdentite(nouvelle);
    setOuvert(false);
  }, [etat.serverId, etat.nom]);

  return (
    <>
      <button
        type="button"
        onClick={() => setOuvert(true)}
        title={identite ? "Changer de personne à la caisse" : "S'identifier à la caisse"}
        style={{
          display: "flex",
          alignItems: "center",
          gap: 8,
          height: 42,
          padding: "0 14px",
          borderRadius: 12,
          border: "none",
          cursor: "pointer",
          background: identite ? "#E7F6EC" : "#F5F3F1",
          color: identite ? "#1F7A4C" : "#5C5560",
          font: "600 12.5px var(--font)",
          whiteSpace: "nowrap",
        }}
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
          <circle cx="12" cy="8" r="3.4" />
          <path d="M4.5 20a7.5 7.5 0 0115 0" />
        </svg>
        {identite ? identite.nom.split(" ")[0] : "S'identifier"}
      </button>

      {ouvert && (
        <div
          role="dialog"
          aria-modal="true"
          onClick={() => setOuvert(false)}
          style={{ position: "fixed", inset: 0, zIndex: 95, background: "rgba(23,19,28,.4)", display: "flex", alignItems: "center", justifyContent: "center", padding: 20 }}
        >
          <form
            action={action}
            onClick={(e) => e.stopPropagation()}
            style={{ width: 380, maxWidth: "92vw", background: "#fff", borderRadius: 20, padding: 26, boxShadow: "0 30px 70px rgba(23,19,28,.3)", fontFamily: "var(--font)" }}
          >
            <div style={{ font: "800 19px var(--font)", color: "#1A1520" }}>Qui est à la caisse&nbsp;?</div>
            <div style={{ font: "500 12.5px/1.7 var(--font)", color: "#5C5560", margin: "8px 0 16px" }}>
              Votre code à quatre chiffres. Il n&apos;ouvre aucun accès — il sert
              à savoir <b>qui</b> a ouvert le tiroir, accordé une remise ou
              clôturé le service.
            </div>

            <input
              name="pin"
              type="password"
              inputMode="numeric"
              autoComplete="off"
              maxLength={4}
              autoFocus
              placeholder="••••"
              aria-label="Code à quatre chiffres"
              style={{ width: "100%", height: 58, borderRadius: 14, border: "1.5px solid #E4DFDA", background: "#FBFAF8", textAlign: "center", font: "800 28px var(--font)", letterSpacing: 14, color: "#1A1520", outline: "none" }}
            />

            {etat.error && (
              <div style={{ marginTop: 10, font: "600 12.5px var(--font)", color: "#B23B3B", textAlign: "center" }}>
                {etat.error}
              </div>
            )}

            <div style={{ display: "flex", gap: 10, marginTop: 16 }}>
              {identite && (
                <button
                  type="button"
                  onClick={() => {
                    oublierIdentite();
                    setIdentite(null);
                    setOuvert(false);
                  }}
                  style={{ flex: 1, height: 46, borderRadius: 13, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 13px var(--font)", cursor: "pointer" }}
                >
                  Me déconnecter
                </button>
              )}
              <SubmitButton
                pendingLabel="…"
                style={{ flex: 1.4, height: 46, borderRadius: 13, border: "none", background: colors.brand, color: "#fff", font: "700 14px var(--font)", cursor: "pointer" }}
              >
                Valider
              </SubmitButton>
            </div>
          </form>
        </div>
      )}
    </>
  );
}
