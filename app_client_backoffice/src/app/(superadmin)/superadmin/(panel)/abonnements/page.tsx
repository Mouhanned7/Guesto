import { getAllSubscriptions, isBackofficeSchemaReady } from "@/data/superadmin";
import { setSubscription, recordSubscriptionPayment } from "@/lib/superadmin-actions";
import { PLAN_PRICES, plans } from "@/data/admin";
import { price } from "@/lib/format";
import { colors } from "@/lib/theme";

const ACCENT = "#8A4FBE";
const COLS = "1.5fr 1fr 1fr 1fr 1.6fr";

const STATUS_FR: Record<string, { label: string; bg: string; fg: string }> = {
  active: { label: "Actif", bg: "#E7F6EC", fg: "#1F9D5B" },
  trialing: { label: "Essai", bg: "#EAF1FE", fg: "#4285F4" },
  past_due: { label: "Impayé", bg: "#FDF0E3", fg: "#C7841E" },
  canceled: { label: "Annulé", bg: "#FDECEC", fg: "#D64545" },
};

const select: React.CSSProperties = {
  height: 38,
  border: "1px solid #E4DFDA",
  borderRadius: 11,
  padding: "0 10px",
  font: "600 12px var(--font)",
  color: "#1A1520",
  background: "#fff",
  outline: "none",
};

export default async function SuperSubscriptionsPage() {
  // Patch SQL absent : le layout affiche l'écran d'installation.
  if (!(await isBackofficeSchemaReady())) return null;

  const subs = await getAllSubscriptions();
  const mrr = subs
    .filter((s) => s.status && ["active", "trialing"].includes(s.status))
    .reduce((sum, s) => sum + (s.price ?? 0), 0);

  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Abonnements</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            Starter {PLAN_PRICES.starter} / Pro {PLAN_PRICES.pro} / Premium {PLAN_PRICES.premium} DT/mois
          </div>
        </div>
        <div style={{ padding: "10px 18px", borderRadius: 13, background: "#F5EEF9", textAlign: "right" }}>
          <div style={{ font: "800 20px var(--font)", color: ACCENT }}>{price(mrr)}</div>
          <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>revenu mensuel récurrent</div>
        </div>
      </div>

      {/* header */}
      <div className="admin-table-head" style={{ display: "grid", gridTemplateColumns: COLS, gap: 12, padding: "22px 20px 10px", font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".04em" }}>
        <span>RESTAURANT</span><span>PLAN</span><span>STATUT</span><span>ÉCHÉANCE</span><span>GESTION</span>
      </div>

      <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
        {subs.map((s) => {
          const st = s.status ? STATUS_FR[s.status] : null;
          return (
            <div key={s.restaurantId} style={{ display: "grid", gridTemplateColumns: COLS, gap: 12, alignItems: "center", padding: "14px 20px", borderRadius: 15, background: "#fff", boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
              <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{s.restaurantName}</span>
              <span style={{ font: "600 13px var(--font)", color: s.plan ? "#1A1520" : "#9A9299", textTransform: "capitalize" }}>
                {s.plan ?? "—"}{s.price ? ` · ${s.price.toLocaleString("fr-FR")} DT` : ""}
              </span>
              {st ? (
                <span style={{ justifySelf: "start", padding: "5px 12px", borderRadius: 11, background: st.bg, color: st.fg, font: "600 12px var(--font)" }}>{st.label}</span>
              ) : (
                <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>Sans abonnement</span>
              )}
              <span style={{ font: "500 13px var(--font)", color: "#5C5560" }}>{s.periodEnd ?? "—"}</span>

              <div style={{ display: "flex", gap: 8, alignItems: "center", flexWrap: "wrap" }}>
                {/* attribution / changement de plan */}
                <form action={setSubscription} style={{ display: "flex", gap: 8, alignItems: "center" }}>
                  <input type="hidden" name="restaurantId" value={s.restaurantId} />
                  <select name="plan" defaultValue={s.plan ?? "starter"} style={select} aria-label="Plan">
                    {plans.map((p) => (
                      <option key={p.name} value={p.name.toLowerCase()}>{p.name}</option>
                    ))}
                  </select>
                  <select name="status" defaultValue={s.status ?? "active"} style={select} aria-label="Statut">
                    <option value="active">Actif</option>
                    <option value="trialing">Essai</option>
                    <option value="past_due">Impayé</option>
                    <option value="canceled">Annulé</option>
                  </select>
                  <button type="submit" style={{ height: 38, padding: "0 14px", borderRadius: 11, border: "none", cursor: "pointer", background: ACCENT, color: "#fff", font: "700 12px var(--font)" }}>
                    Appliquer
                  </button>
                </form>
                {/* encaissement du mois → revenu plateforme */}
                {s.price != null && (
                  <form action={recordSubscriptionPayment}>
                    <input type="hidden" name="restaurantId" value={s.restaurantId} />
                    <input type="hidden" name="amount" value={String(s.price)} />
                    <button type="submit" title="Enregistre le paiement mensuel dans les revenus Guesto" style={{ height: 38, padding: "0 14px", borderRadius: 11, border: `1px solid ${colors.success}55`, cursor: "pointer", background: "#fff", color: colors.success, font: "600 12px var(--font)" }}>
                      + Encaisser {s.price.toLocaleString("fr-FR")} DT
                    </button>
                  </form>
                )}
              </div>
            </div>
          );
        })}
      </div>

      <div style={{ font: "400 12px/1.6 var(--font)", color: "#B0A8AE", marginTop: 18, maxWidth: 640 }}>
        En production, la création et le renouvellement des abonnements seront pilotés par les
        webhooks de facturation (Flouci/Konnect) côté service_role — cet écran restera l&apos;outil
        de supervision et de correction manuelle de l&apos;équipe.
      </div>
    </div>
  );
}
