import type { ReactNode } from "react";
import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { getPlatformStats, isBackofficeSchemaReady } from "@/data/superadmin";
import { price } from "@/lib/format";
import { colors } from "@/lib/theme";

const ACCENT = "#8A4FBE";
const card: React.CSSProperties = { background: "#fff", borderRadius: 18, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

export default async function SuperAdminDashboard() {
  // Patch SQL absent : le layout affiche l'écran d'installation.
  if (!(await isBackofficeSchemaReady())) return null;

  const stats = await getPlatformStats();
  const maxRevenue = Math.max(...stats.topRestaurants.map((r) => r.revenue), 1);

  return (
    <div>
      <RealtimeRefresher table="orders" />
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Vue d&apos;ensemble</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Activité de la plateforme sur les 30 derniers jours.
      </div>

      {/* KPI row */}
      <div style={{ display: "grid", gridTemplateColumns: "repeat(4,1fr)", gap: 18, marginTop: 22 }}>
        <Kpi
          label="Volume d'affaires (30 j)"
          value={price(stats.gmv30)}
          sub={`${stats.ordersToday} commande${stats.ordersToday > 1 ? "s" : ""} aujourd'hui`}
          iconBg="rgba(138,79,190,.12)"
          icon={<ChartIcon color={ACCENT} />}
        />
        <Kpi
          label="Commissions Guesto (30 j)"
          value={price(stats.commission30)}
          sub="part plateforme sur les ventes"
          iconBg="rgba(244,104,46,.12)"
          icon={<DollarIcon color={colors.brand} />}
        />
        <Kpi
          label="Abonnements (MRR)"
          value={price(stats.mrr)}
          sub="restaurants actifs + essais"
          iconBg="rgba(31,157,91,.12)"
          icon={<CardIcon color={colors.success} />}
        />
        <Kpi
          label="Restaurants"
          value={`${stats.activeRestaurants}/${stats.restaurantCount}`}
          sub="actifs / inscrits"
          iconBg="rgba(66,133,244,.12)"
          icon={<HomeIcon color={colors.info} />}
        />
      </div>

      {/* `admin-stack-sm` : sur mobile ces deux colonnes s'empilent — le top
          restaurants ne se lit pas sur une demi-largeur de téléphone. */}
      <div className="admin-stack-sm" style={{ display: "grid", gridTemplateColumns: "1.5fr 1fr", gap: 18, marginTop: 20 }}>
        {/* top restaurants */}
        <div style={{ ...card, padding: 22 }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
            <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Top restaurants (CA encaissé 30 j)</span>
            <Link href="/superadmin/restaurants" style={{ font: "600 12px var(--font)", color: ACCENT }}>Voir tout</Link>
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: 13, marginTop: 18 }}>
            {stats.topRestaurants.length === 0 && (
              <div style={{ font: "500 13px var(--font)", color: "#9A9299", padding: "12px 0" }}>Aucune vente sur la période.</div>
            )}
            {stats.topRestaurants.map((r) => (
              <div key={r.name} style={{ display: "flex", alignItems: "center", gap: 10 }}>
                <div style={{ flex: "0 1 150px", minWidth: 84 }}>
                  <div style={{ font: "600 13px var(--font)", color: "#1A1520", whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{r.name}</div>
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{r.city} · {r.orders} cmd</div>
                </div>
                <div style={{ flex: 1, minWidth: 40, height: 9, borderRadius: 5, background: "#F0ECE8", overflow: "hidden" }}>
                  <div style={{ width: `${Math.round((r.revenue / maxRevenue) * 100)}%`, height: "100%", background: ACCENT, borderRadius: 5 }} />
                </div>
                <span style={{ font: "700 13px var(--font)", color: "#1A1520", minWidth: 72, textAlign: "right", whiteSpace: "nowrap" }}>{price(r.revenue)}</span>
              </div>
            ))}
          </div>
        </div>

        {/* communauté + actions rapides */}
        <div style={{ display: "flex", flexDirection: "column", gap: 14 }}>
          <div style={{ ...card, padding: "18px 20px", display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 40, height: 40, borderRadius: 12, background: "rgba(66,133,244,.12)", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <UsersIcon color={colors.info} />
            </div>
            <div>
              <div style={{ font: "800 22px var(--font)", color: "#1A1520" }}>{stats.clientCount.toLocaleString("fr-FR")}</div>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>clients inscrits</div>
            </div>
            <div style={{ marginLeft: "auto", textAlign: "right" }}>
              <div style={{ font: "800 22px var(--font)", color: "#1A1520" }}>{stats.serverCount}</div>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>serveurs</div>
            </div>
          </div>

          <Link href="/superadmin/serveurs" style={{ ...card, padding: "18px 20px", display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 40, height: 40, borderRadius: 12, background: stats.pendingVerifications ? "#FDF0E3" : "#E7F6EC", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <ShieldIcon color={stats.pendingVerifications ? colors.amber : colors.success} />
            </div>
            <div>
              <div style={{ font: "800 22px var(--font)", color: "#1A1520" }}>{stats.pendingVerifications}</div>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>identité{stats.pendingVerifications > 1 ? "s" : ""} de serveur à vérifier</div>
            </div>
            <span style={{ marginLeft: "auto", font: "600 12px var(--font)", color: ACCENT }}>Traiter →</span>
          </Link>

          <Link href="/superadmin/revenus" style={{ ...card, padding: "18px 20px", display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 40, height: 40, borderRadius: 12, background: "rgba(138,79,190,.12)", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <ChartIcon color={ACCENT} />
            </div>
            <div>
              <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>Revenus plateforme</div>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>commissions, abonnements, conversions</div>
            </div>
            <span style={{ marginLeft: "auto", font: "600 12px var(--font)", color: ACCENT }}>Détails →</span>
          </Link>
        </div>
      </div>
    </div>
  );
}

function Kpi({ label, value, sub, icon, iconBg }: { label: string; value: string; sub: string; icon: ReactNode; iconBg: string }) {
  return (
    <div style={{ ...card, padding: 20 }}>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
        <span style={{ font: "500 13px var(--font)", color: "#9A9299" }}>{label}</span>
        <div style={{ width: 34, height: 34, borderRadius: 10, background: iconBg, display: "flex", alignItems: "center", justifyContent: "center" }}>{icon}</div>
      </div>
      <div style={{ font: "800 26px var(--font)", color: "#1A1520", marginTop: 10 }}>{value}</div>
      <div style={{ font: "600 12px var(--font)", color: "#9A9299", marginTop: 2 }}>{sub}</div>
    </div>
  );
}

function DollarIcon({ color }: { color: string }) {
  return <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="2"><path d="M12 1v22M17 5H9.5a3.5 3.5 0 000 7h5a3.5 3.5 0 010 7H6" /></svg>;
}
function ChartIcon({ color }: { color: string }) {
  return <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="1.9"><path d="M3 3v18h18" /><path d="M7 15l4-5 3 3 5-7" /></svg>;
}
function CardIcon({ color }: { color: string }) {
  return <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="1.9"><rect x="3" y="5" width="18" height="14" rx="2.5" /><path d="M3 10h18" /></svg>;
}
function HomeIcon({ color }: { color: string }) {
  return <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="1.9"><path d="M3 10l9-7 9 7" /><path d="M5 8.5V21h14V8.5" /></svg>;
}
function UsersIcon({ color }: { color: string }) {
  return <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="1.9"><circle cx="9" cy="8" r="3.2" /><path d="M3 20a6 6 0 0112 0" /><path d="M16 5.5a3 3 0 010 5.5M21 20a6 6 0 00-4-5.6" /></svg>;
}
function ShieldIcon({ color }: { color: string }) {
  return <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="1.9"><path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z" /><path d="M9 12l2 2 4-4" /></svg>;
}
