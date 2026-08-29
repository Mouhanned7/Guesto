"use client";

import { useActionState, useState } from "react";
import { transferServer, type AccountState } from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";

/**
 * Muter un serveur d'un établissement à un autre — ou l'en retirer.
 *
 * Le chemin normal reste l'invitation par l'owner. Celui-ci est le geste de
 * l'équipe Guesto quand ce chemin est bloqué : restaurant fermé, owner
 * injoignable, serveur coincé dans une équipe qui n'existe plus.
 *
 * Le panneau est replié et annonce l'affectation actuelle : on ne mute pas un
 * serveur sans savoir d'où il vient.
 */
export default function ServerTransfer({
  serverId,
  serverName,
  currentTeams,
  currentIds,
  restaurants,
}: {
  serverId: string;
  serverName: string;
  /** Noms des établissements où il est actif — souvent un seul, parfois zéro. */
  currentTeams: string[];
  currentIds: string[];
  restaurants: { id: string; name: string }[];
}) {
  const [open, setOpen] = useState(false);
  const [choix, setChoix] = useState(currentIds[0] ?? "");
  const [state, action, pending] = useActionState<AccountState, FormData>(transferServer, {});

  const actuel = currentTeams.length ? currentTeams.join(" · ") : "aucun établissement";
  const inchange = choix === (currentIds[0] ?? "");

  return (
    <div style={{ marginTop: 10 }}>
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        style={{ display: "inline-flex", alignItems: "center", gap: 7, padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: ACCENT, font: "600 11.5px var(--font)" }}
      >
        {open ? "Masquer ▲" : "🔄 Changer d'établissement ▾"}
      </button>

      {open && (
        <div style={{ marginTop: 10, padding: 14, borderRadius: 14, background: "#FAF8F6", border: "1px solid #ECE8E4" }}>
          <div style={{ font: "500 12px/1.6 var(--font)", color: "#5C5560" }}>
            Actuellement : <b style={{ color: "#1A1520" }}>{actuel}</b>.
          </div>
          <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
            L&apos;ancienne affectation est clôturée à la date du jour et les deux
            owners sont prévenus. Les tables assignées repartent à zéro — elles
            désignaient des tables de l&apos;ancien restaurant ; {serverName.split(" ")[0]}{" "}
            couvrira toute la salle jusqu&apos;à ce que le nouvel owner lui en
            attribue.
          </div>

          <form action={action} style={{ marginTop: 12, display: "flex", gap: 9, flexWrap: "wrap", alignItems: "center" }}>
            <input type="hidden" name="serverId" value={serverId} />
            <select
              name="restaurantId"
              value={choix}
              onChange={(e) => setChoix(e.target.value)}
              style={{ height: 40, minWidth: 200, flex: "1 1 200px", borderRadius: 11, border: "1px solid #E4DFDA", padding: "0 10px", font: "500 13px var(--font)", color: "#1A1520", background: "#fff" }}
            >
              <option value="">— Aucun établissement (retirer) —</option>
              {restaurants.map((r) => (
                <option key={r.id} value={r.id}>
                  {r.name}
                </option>
              ))}
            </select>

            <button
              type="submit"
              disabled={pending || inchange}
              style={{
                height: 40,
                padding: "0 18px",
                borderRadius: 11,
                border: "none",
                cursor: pending || inchange ? "default" : "pointer",
                background: pending || inchange ? "#E4DFDA" : ACCENT,
                color: pending || inchange ? "#9A9299" : "#fff",
                font: "700 12.5px var(--font)",
              }}
            >
              {pending ? "Transfert…" : inchange ? "Aucun changement" : "Transférer"}
            </button>
          </form>

          {state.error && (
            <div role="alert" style={{ font: "500 12px/1.5 var(--font)", color: "#D64545", marginTop: 8 }}>
              {state.error}
            </div>
          )}
          {state.ok && (
            <div style={{ font: "600 12px var(--font)", color: "#1F9D5B", marginTop: 8 }}>{state.ok}</div>
          )}
        </div>
      )}
    </div>
  );
}
