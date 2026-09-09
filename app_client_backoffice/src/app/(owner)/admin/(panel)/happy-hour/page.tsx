import { getHappyHours } from "@/data/admin";
import { basculerHappyHour, supprimerHappyHour } from "@/lib/admin-actions";
import HappyHourForm from "@/components/admin/HappyHourForm";
import SubmitButton from "@/components/ui/SubmitButton";
import { colors } from "@/lib/theme";

/** 0 = dimanche, comme `extract(dow …)` côté Postgres. */
const JOURS = ["Dim", "Lun", "Mar", "Mer", "Jeu", "Ven", "Sam"];

/**
 * HAPPY HOUR — des remises qui s'ouvrent et se ferment toutes seules.
 *
 * Le réglage est volontairement pauvre : un nom, des jours, deux heures, un
 * pourcentage. Tout ce qu'on pourrait ajouter (par produit, par palier, par
 * quantité) transformerait un geste de dix secondes en formulaire, et un
 * restaurateur qui doit réfléchir cinq minutes ne s'en sert jamais.
 */
export default async function HappyHourPage() {
  const { plages, fuseau, disponible } = await getHappyHours();

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Happy hour</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Des remises qui s&apos;appliquent toutes seules, à l&apos;heure dite — sur
        l&apos;app client, dans l&apos;app serveur et à la caisse.
      </div>

      {!disponible ? (
        <div style={{ marginTop: 22, padding: "16px 18px", borderRadius: 16, background: "#FDF0E3", font: "600 13px/1.7 var(--font)", color: "#8A6A1F" }}>
          Le happy hour n&apos;est pas encore activé en base. Exécutez
          <b> supabase/happy-hour.sql</b> dans le SQL Editor de Supabase, puis
          rechargez cette page.
        </div>
      ) : (
        <>
          {/* LE FUSEAU, affiché. PostgreSQL travaille en UTC : si celui-ci est
              faux, toutes les plages seront décalées d'une heure, et c'est le
              genre d'erreur qu'on met une semaine à comprendre. */}
          <div style={{ marginTop: 18, font: "500 12px var(--font)", color: "#9A9299" }}>
            Heures interprétées dans le fuseau <b style={{ color: "#5C5560" }}>{fuseau}</b>.
          </div>

          <HappyHourForm />

          <div style={{ marginTop: 26, display: "flex", flexDirection: "column", gap: 12 }}>
            {plages.length === 0 && (
              <div style={{ padding: "18px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}>
                Aucune plage pour l&apos;instant.
              </div>
            )}

            {plages.map((h) => (
              <div
                key={h.id}
                style={{ display: "flex", alignItems: "center", gap: 16, flexWrap: "wrap", padding: "16px 20px", borderRadius: 16, background: "#fff", boxShadow: "0 8px 24px rgba(23,19,28,.05)", opacity: h.actif ? 1 : 0.6 }}
              >
                <div style={{ minWidth: 180, flex: 1 }}>
                  <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>{h.nom}</div>
                  <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 3 }}>
                    {h.debut} → {h.fin}
                    {/* Une plage qui franchit minuit se lit mal sans le dire. */}
                    {h.fin < h.debut && " (le lendemain)"}
                    {" · "}
                    {h.jours.length === 0
                      ? "tous les jours"
                      : h.jours.map((j) => JOURS[j] ?? "?").join(", ")}
                  </div>
                </div>

                <div style={{ font: "800 19px var(--font)", color: colors.brand, flex: "none" }}>
                  −{h.remisePourcent}%
                </div>

                <form action={basculerHappyHour} style={{ flex: "none" }}>
                  <input type="hidden" name="id" value={h.id} />
                  <input type="hidden" name="actif" value={h.actif ? "false" : "true"} />
                  <SubmitButton
                    pendingLabel="…"
                    style={{ height: 38, padding: "0 14px", borderRadius: 11, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 12px var(--font)", cursor: "pointer" }}
                  >
                    {h.actif ? "Suspendre" : "Réactiver"}
                  </SubmitButton>
                </form>

                <form action={supprimerHappyHour} style={{ flex: "none" }}>
                  <input type="hidden" name="id" value={h.id} />
                  <SubmitButton
                    danger
                    pendingLabel="…"
                    confirmTitle={`Supprimer « ${h.nom} » ?`}
                    confirm="La plage disparaît définitivement. Pour l'arrêter sans la perdre, suspendez-la plutôt."
                    confirmLabel="Supprimer"
                    abortLabel="Retour"
                    style={{ height: 38, padding: "0 14px", borderRadius: 11, border: `1px solid ${colors.danger}33`, background: "#fff", color: colors.danger, font: "600 12px var(--font)" }}
                  >
                    Supprimer
                  </SubmitButton>
                </form>
              </div>
            ))}
          </div>

          <div style={{ marginTop: 22, padding: "14px 18px", borderRadius: 14, background: "#F5F3F1", font: "500 12px/1.7 var(--font)", color: "#5C5560" }}>
            <b>Ce qu&apos;il faut savoir.</b> Une remise horaire ne se cumule
            jamais avec un prix d&apos;offre : c&apos;est le prix <b>le plus bas</b> des
            deux qui s&apos;applique. Deux plages qui se chevauchent ne
            s&apos;additionnent pas non plus — le convive a droit à la meilleure.
            Enfin, le menu du convive est en cache cinq minutes : à la bascule
            d&apos;une plage, le prix affiché peut retarder d&apos;autant, mais
            le panier porte toujours le prix relu à l&apos;ajout.
          </div>
        </>
      )}
    </div>
  );
}
