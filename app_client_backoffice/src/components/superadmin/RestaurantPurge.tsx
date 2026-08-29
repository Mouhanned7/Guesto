"use client";

import { useActionState, useEffect, useState, useTransition } from "react";
import {
  getPurgeCounts,
  purgeRestaurantLogs,
  type PurgeCounts,
  type PurgeState,
} from "@/lib/superadmin-actions";

const DANGER = "#D64545";

/**
 * Efface l'historique d'exploitation d'un restaurant : commandes, paiements,
 * avis, points et revenus liés. Le menu, les tables, les serveurs et le compte
 * restent en place — on remet un service à zéro, on ne ferme pas la maison.
 *
 * TROIS FREINS DÉLIBÉRÉS, parce que c'est la seule action du superadmin qui
 * détruit des données sans rien laisser derrière :
 *   1. le panneau est replié par défaut ;
 *   2. il annonce les VRAIS chiffres, lus en base à l'ouverture — « 412
 *      commandes » et « 3 commandes » n'appellent pas la même réflexion ;
 *   3. le nom du restaurant doit être retapé pour armer le bouton.
 *
 * Un simple « êtes-vous sûr ? » ne suffisait pas ici : on apprend à cliquer
 * « oui » sans lire. Retaper un nom oblige à regarder LEQUEL.
 */
export default function RestaurantPurge({ id, name }: { id: string; name: string }) {
  const [open, setOpen] = useState(false);
  const [counts, setCounts] = useState<PurgeCounts | null>(null);
  const [countError, setCountError] = useState<string | null>(null);
  const [saisie, setSaisie] = useState("");
  const [loading, startLoading] = useTransition();
  const [state, action, pending] = useActionState<PurgeState, FormData>(purgeRestaurantLogs, {});

  // Les compteurs se relisent à l'ouverture ET après une purte réussie : sans
  // cela le panneau continuerait d'annoncer les lignes qu'il vient d'effacer.
  useEffect(() => {
    if (!open) return;
    startLoading(async () => {
      const res = await getPurgeCounts(id);
      if (res.error) setCountError(res.error);
      else setCounts(res.counts ?? null);
    });
  }, [open, id, state.ok]);

  useEffect(() => {
    if (state.ok) setSaisie("");
  }, [state.ok]);

  const total = counts
    ? counts.orders + counts.payments + counts.ratings + counts.productReviews + counts.points + counts.revenues
    : 0;
  const arme = saisie.trim().length > 0 && !pending;

  const ligne = (libelle: string, n: number) => (
    <div key={libelle} style={{ display: "flex", justifyContent: "space-between", gap: 10, font: "500 12px var(--font)", color: "#5C5560", padding: "3px 0" }}>
      <span>{libelle}</span>
      <b style={{ color: n > 0 ? "#1A1520" : "#B0A8AE" }}>{n}</b>
    </div>
  );

  return (
    <div style={{ marginTop: 10 }}>
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        style={{ display: "inline-flex", alignItems: "center", gap: 7, padding: "6px 12px", borderRadius: 10, border: "1px solid #F3D2D2", cursor: "pointer", background: "#fff", color: DANGER, font: "600 11.5px var(--font)" }}
      >
        {open ? "Masquer ▲" : "🧹 Effacer le journal ▾"}
      </button>

      {open && (
        <div style={{ marginTop: 10, padding: 14, borderRadius: 14, background: "#FDECEC", border: "1px solid #F3D2D2" }}>
          <div style={{ font: "700 13px var(--font)", color: "#8C2F2B" }}>
            Effacer tout l&apos;historique de « {name} »
          </div>
          <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#8C2F2B", marginTop: 4 }}>
            Le menu, les tables, les serveurs et le compte ne bougent pas. Les
            commandes, paiements, avis, points <b>et les revenus de plateforme</b>{" "}
            partent définitivement — ces revenus sont calculés depuis ces
            commandes, les garder afficherait une commission sur des commandes
            qui n&apos;existent plus. Exportez-les avant si votre comptabilité en
            dépend.
          </div>

          <div style={{ marginTop: 12, padding: "10px 12px", borderRadius: 11, background: "#fff" }}>
            {loading && !counts ? (
              <div style={{ font: "500 12px var(--font)", color: "#9A9299" }}>Comptage…</div>
            ) : countError ? (
              <div style={{ font: "500 12px var(--font)", color: DANGER }}>{countError}</div>
            ) : counts ? (
              <>
                {ligne("Commandes", counts.orders)}
                {ligne("Paiements", counts.payments)}
                {ligne("Avis restaurant / serveur", counts.ratings)}
                {ligne("Avis produits", counts.productReviews)}
                {ligne("Points de fidélité", counts.points)}
                {ligne("Revenus de plateforme", counts.revenues)}
                <div style={{ height: 1, background: "#ECE8E4", margin: "7px 0" }} />
                <div style={{ display: "flex", justifyContent: "space-between", font: "700 12.5px var(--font)", color: "#1A1520" }}>
                  <span>Lignes effacées</span>
                  <span>{total}</span>
                </div>
              </>
            ) : null}
          </div>

          <form action={action} style={{ marginTop: 12 }}>
            <input type="hidden" name="restaurantId" value={id} />
            <label htmlFor={`purge-${id}`} style={{ display: "block", font: "600 11.5px var(--font)", color: "#8C2F2B", marginBottom: 5 }}>
              Retapez <b>{name}</b> pour confirmer
            </label>
            <input
              id={`purge-${id}`}
              name="confirmName"
              value={saisie}
              onChange={(e) => setSaisie(e.target.value)}
              autoComplete="off"
              placeholder={name}
              style={{ width: "100%", height: 40, borderRadius: 11, border: "1px solid #E4DFDA", padding: "0 12px", font: "500 13px var(--font)", color: "#1A1520", outline: "none", boxSizing: "border-box", background: "#fff" }}
            />

            <button
              type="submit"
              disabled={!arme || total === 0}
              style={{
                marginTop: 10,
                height: 42,
                padding: "0 18px",
                borderRadius: 12,
                border: "none",
                cursor: arme && total > 0 ? "pointer" : "default",
                background: arme && total > 0 ? DANGER : "#E4DFDA",
                color: arme && total > 0 ? "#fff" : "#9A9299",
                font: "700 12.5px var(--font)",
              }}
            >
              {pending
                ? "Effacement…"
                : total === 0
                  ? "Rien à effacer"
                  : `Effacer définitivement ${total} ligne${total > 1 ? "s" : ""}`}
            </button>

            {state.error && (
              <div role="alert" style={{ font: "500 12px/1.5 var(--font)", color: DANGER, marginTop: 8 }}>
                {state.error}
              </div>
            )}
            {state.ok && (
              <div style={{ font: "600 12px var(--font)", color: "#1F9D5B", marginTop: 8 }}>{state.ok}</div>
            )}
          </form>
        </div>
      )}
    </div>
  );
}
