import { getPlatformRevenues, isBackofficeSchemaReady } from "@/data/superadmin";
import { price } from "@/lib/format";
import { colors } from "@/lib/theme";

const ACCENT = "#8A4FBE";
const card: React.CSSProperties = { background: "#fff", borderRadius: 18, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

const KIND_FR: Record<string, string> = {
  commission: "Commission sur vente",
  subscription: "Abonnement",
  tip_conversion: "Conversion de tips",
  points_pack: "Pack de points",
};

export default async function SuperRevenuesPage() {
  // Patch SQL absent : le layout affiche l'écran d'installation.
  if (!(await isBackofficeSchemaReady())) return null;

  const rev = await getPlatformRevenues();
  const total = rev.totalCommission + rev.totalSubscription + rev.totalOther;
  const maxMonth = Math.max(
    ...rev.byMonth.map((m) => m.commission + m.subscription),
    1,
  );

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Revenus Guesto</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Part plateforme : commissions sur ventes, abonnements owners et services annexes.
      </div>

      {/* KPI row */}
      <div style={{ display: "grid", gridTemplateColumns: "repeat(4,1fr)", gap: 18, marginTop: 22 }}>
        <Kpi label="Total enregistré" value={price(total)} color="#1A1520" />
        <Kpi label="Commissions sur ventes" value={price(rev.totalCommission)} color={colors.brand} />
        <Kpi label="Abonnements" value={price(rev.totalSubscription)} color={ACCENT} />
        <Kpi label="Autres (tips, packs)" value={price(rev.totalOther)} color={colors.info} />
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "1.4fr 1fr", gap: 18, marginTop: 20 }}>
        {/* barres par mois */}
        <div style={{ ...card, padding: 22 }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
            <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>6 derniers mois</span>
            <div style={{ display: "flex", gap: 14 }}>
              <LegendDot color={colors.brand} label="Commissions" />
              <LegendDot color={ACCENT} label="Abonnements" />
            </div>
          </div>
          <div style={{ display: "flex", alignItems: "flex-end", gap: 18, height: 190, marginTop: 22, padding: "0 4px" }}>
            {rev.byMonth.map((m) => {
              const hCom = Math.round((m.commission / maxMonth) * 170);
              const hSub = Math.round((m.subscription / maxMonth) * 170);
              return (
                <div key={m.month} style={{ flex: 1, display: "flex", flexDirection: "column", alignItems: "center", gap: 8 }} title={`${price(m.commission)} commissions · ${price(m.subscription)} abonnements`}>
                  <div style={{ width: "100%", display: "flex", flexDirection: "column", justifyContent: "flex-end", height: 170, gap: 2 }}>
                    <div style={{ width: "100%", height: Math.max(hSub, m.subscription > 0 ? 6 : 0), background: ACCENT, borderRadius: 6 }} />
                    <div style={{ width: "100%", height: Math.max(hCom, m.commission > 0 ? 6 : 2), background: colors.brand, borderRadius: 6 }} />
                  </div>
                  <span style={{ font: "500 11px var(--font)", color: "#B0A8AE", textTransform: "capitalize" }}>{m.month}</span>
                </div>
              );
            })}
          </div>
        </div>

        {/* dernières écritures */}
        <div style={{ ...card, padding: 22 }}>
          <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Dernières écritures</span>
          <div style={{ display: "flex", flexDirection: "column", marginTop: 12 }}>
            {rev.recent.length === 0 && (
              <div style={{ font: "500 13px var(--font)", color: "#9A9299", padding: "16px 0", textAlign: "center" }}>
                Aucun revenu enregistré pour le moment.
              </div>
            )}
            {rev.recent.map((r, i) => (
              <div key={i} style={{ display: "flex", alignItems: "center", gap: 10, padding: "9px 0", borderBottom: i < rev.recent.length - 1 ? "1px solid #F0ECE8" : "none" }}>
                <span style={{ width: 9, height: 9, borderRadius: "50%", background: r.kind === "commission" ? colors.brand : r.kind === "subscription" ? ACCENT : colors.info, flex: "none" }} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ font: "600 12px var(--font)", color: "#1A1520" }}>{KIND_FR[r.kind] ?? r.kind}</div>
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{r.restaurant} · {r.date}</div>
                </div>
                <span style={{ font: "700 12px var(--font)", color: "#1A1520" }}>{price(r.amount)}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}

function Kpi({ label, value, color }: { label: string; value: string; color: string }) {
  return (
    <div style={{ ...card, padding: 20 }}>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299" }}>{label}</div>
      <div style={{ font: "800 24px var(--font)", color, marginTop: 8 }}>{value}</div>
    </div>
  );
}

function LegendDot({ color, label }: { color: string; label: string }) {
  return (
    <span style={{ display: "flex", alignItems: "center", gap: 6 }}>
      <span style={{ width: 10, height: 10, borderRadius: 3, background: color }} />
      <span style={{ font: "500 12px var(--font)", color: "#5C5560" }}>{label}</span>
    </span>
  );
}
