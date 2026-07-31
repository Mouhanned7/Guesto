import type { ReactNode } from "react";
import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import ReviewsPanel from "@/components/admin/ReviewsPanel";
import { getOwner, getDashboardStats, getAdminReviews, type StageTiming } from "@/data/admin";

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

export default async function DashboardPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const days = (await searchParams).periode === "30" ? 30 : 7;
  const [owner, stats, reviews] = await Promise.all([
    getOwner(),
    getDashboardStats(days as 7 | 30),
    getAdminReviews(),
  ]);
  const live = stats.liveOrders.slice(0, 3);

  const split = stats.paymentSplit;
  const pct = (n: number) => (split.total ? Math.round((n / split.total) * 100) : 0);
  const paidPct = pct(split.paid);
  const partialPct = pct(split.partial);
  const unpaidPct = Math.max(0, 100 - paidPct - partialPct);

  return (
    <div>
      {/* KPIs, ventes et « commandes en cours » vivent en TEMPS RÉEL : chaque
          nouvelle commande, article ou paiement re-fetche le dashboard. */}
      <RealtimeRefresher tables={["orders", "order_items", "payments"]} />

      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Bonjour {owner.firstName} 👋</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>Voici l&apos;activité de votre restaurant aujourd&apos;hui.</div>

      {/* KPI row */}
      <div style={{ display: "grid", gridTemplateColumns: "repeat(4,1fr)", gap: 18, marginTop: 22 }}>
        <Kpi label="CA du jour" value={price(stats.caToday)} sub={`${split.paid} commande${split.paid > 1 ? "s" : ""} encaissée${split.paid > 1 ? "s" : ""}`} subColor={colors.success} iconBg="rgba(244,104,46,.12)" icon={<DollarIcon color={colors.brand} />} />
        <Kpi label="Commandes" value={String(stats.ordersToday)} sub={`${stats.inProgress} en cours`} iconBg="rgba(66,133,244,.12)" icon={<ReceiptIcon color={colors.info} />} />
        <Kpi label="Note moyenne" value={stats.avgRating ? stats.avgRating.toFixed(1) : "—"} sub={`${stats.reviewCount} avis`} iconBg="rgba(251,192,45,.16)" icon={<svg width="17" height="17" viewBox="0 0 24 24" fill={colors.star}><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>} />
        <Kpi label="Top produit" value={stats.topProduct?.name ?? "—"} valueSize={20} sub={stats.topProduct ? `${stats.topProduct.sold} vendus` : "aucune vente"} iconImg={stats.topProduct?.image} />
      </div>

      {/* chart + live orders */}
      <div className="admin-stack-sm" style={{ display: "grid", gridTemplateColumns: "1.6fr 1fr", gap: 18, marginTop: 20 }}>
        <div style={{ ...card, padding: 22 }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
            <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Ventes</span>
            <div style={{ display: "flex", gap: 6 }}>
              <Link href="/admin" style={{ padding: "6px 13px", borderRadius: 11, background: days === 7 ? colors.brand : "#F5F3F1", color: days === 7 ? "#fff" : "#9A9299", font: "600 12px var(--font)" }}>7 jours</Link>
              <Link href="/admin?periode=30" style={{ padding: "6px 13px", borderRadius: 11, background: days === 30 ? colors.brand : "#F5F3F1", color: days === 30 ? "#fff" : "#9A9299", font: "600 12px var(--font)" }}>30 jours</Link>
            </div>
          </div>
          {/* `gap` en % plutôt qu'en pixels : sur 30 jours et petit écran, un
              écart fixe de 16 px laissait des barres de 1 px de large. */}
          <div style={{ display: "flex", alignItems: "flex-end", gap: "2%", height: 190, marginTop: 22, padding: "0 4px" }}>
            {stats.salesWeek.map((b, i) => (
              <div key={`${b.day}-${i}`} style={{ flex: 1, minWidth: 0, display: "flex", flexDirection: "column", alignItems: "center", gap: 8 }} title={price(b.total)}>
                <div style={{ width: "100%", height: b.h, background: b.hot ? colors.brand : "#F0DED4", borderRadius: 8 }} />
                <span style={{ font: "500 11px var(--font)", color: "#B0A8AE", whiteSpace: "nowrap", overflow: "hidden" }}>{b.day}</span>
              </div>
            ))}
          </div>
        </div>

        <div style={{ ...card, padding: 22 }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
            <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Commandes en cours</span>
            <Link href="/admin/tables" style={{ font: "600 12px var(--font)", color: colors.brand }}>Voir tout</Link>
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: 11, marginTop: 16 }}>
            {live.length === 0 && (
              <div style={{ font: "500 13px var(--font)", color: "#9A9299", padding: "18px 0", textAlign: "center" }}>
                Aucune commande pour le moment.
              </div>
            )}
            {live.map((o) => (
              <div key={o.id} style={{ display: "flex", alignItems: "center", gap: 12, padding: 11, borderRadius: 13, background: o.hot ? "#FCF1EB" : "#F5F3F1" }}>
                <div style={{ width: 38, height: 38, borderRadius: 11, background: o.hot ? colors.brand : "#E7DFD9", color: o.hot ? "#fff" : "#5C5560", display: "flex", alignItems: "center", justifyContent: "center", font: "700 13px var(--font)" }}>{o.table}</div>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ font: "600 13px var(--font)", color: "#1A1520", whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>
                    {o.customer} · #{o.number}
                  </div>
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{o.ago}</div>
                </div>
                <span style={{ font: "700 13px var(--font)", color: "#1A1520", flex: "none", whiteSpace: "nowrap" }}>{price(o.total)}</span>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* extra stats */}
      <div className="admin-stack-sm" style={{ display: "grid", gridTemplateColumns: "1.15fr 0.95fr 0.9fr", gap: 18, marginTop: 20 }}>
        {/* per server */}
        <div style={{ ...card, padding: 22 }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
            <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Commandes par serveur</span>
            <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>Aujourd&apos;hui</span>
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: 13, marginTop: 16 }}>
            {stats.perServer.length === 0 && (
              <div style={{ font: "500 13px var(--font)", color: "#9A9299", padding: "12px 0" }}>
                Aucune commande servie aujourd&apos;hui.
              </div>
            )}
            {stats.perServer.map((s) => (
              <div key={s.name} style={{ display: "flex", alignItems: "center", gap: 12 }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img loading="lazy" decoding="async" src={s.avatar} alt={s.name} style={{ width: 32, height: 32, borderRadius: 9, objectFit: "cover" }} />
                <span style={{ font: "600 13px var(--font)", color: "#1A1520", width: 64 }}>{s.name}</span>
                <div style={{ flex: 1, height: 9, borderRadius: 5, background: "#F0ECE8", overflow: "hidden" }}>
                  <div style={{ width: `${s.pct}%`, height: "100%", background: s.warn ? colors.brand2 : colors.brand, borderRadius: 5 }} />
                </div>
                <span style={{ font: "700 13px var(--font)", color: "#1A1520", width: 26, textAlign: "right" }}>{s.orders}</span>
              </div>
            ))}
          </div>
        </div>

        {/* payment split */}
        <div style={{ ...card, padding: 22 }}>
          <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Répartition paiements</span>
          <div style={{ display: "flex", alignItems: "center", gap: 18, marginTop: 18 }}>
            <div style={{ width: 104, height: 104, borderRadius: "50%", flex: "none", background: split.total ? `conic-gradient(#1F9D5B 0 ${paidPct}%, #C7841E ${paidPct}% ${paidPct + partialPct}%, #F4682E ${paidPct + partialPct}% 100%)` : "#F0ECE8", display: "flex", alignItems: "center", justifyContent: "center" }}>
              <div style={{ width: 66, height: 66, borderRadius: "50%", background: "#fff", display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center" }}>
                <span style={{ font: "800 18px var(--font)", color: "#1A1520" }}>{split.total}</span>
                <span style={{ font: "500 9px var(--font)", color: "#9A9299" }}>total</span>
              </div>
            </div>
            <div style={{ display: "flex", flexDirection: "column", gap: 10, flex: 1 }}>
              <Legend color={colors.success} label="Payées" value={`${paidPct}%`} />
              <Legend color={colors.amber} label="Partielles" value={`${partialPct}%`} />
              <Legend color={colors.brand} label="Non payées" value={`${unpaidPct}%`} />
            </div>
          </div>
        </div>

        {/* secondary KPIs */}
        <div style={{ display: "flex", flexDirection: "column", gap: 14 }}>
          <MiniKpi value={stats.avgServiceMin != null ? `${stats.avgServiceMin} min` : "—"} label="Temps de service moyen" iconBg="rgba(66,133,244,.12)" icon={<svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke={colors.info} strokeWidth="1.9"><circle cx="12" cy="12" r="9" /><path d="M12 7v5l3 2" /></svg>} />
          <MiniKpi value={price(stats.avgBasket)} label="Panier moyen" iconBg="rgba(31,157,91,.12)" icon={<DollarIcon color={colors.success} />} />
          <MiniKpi value={`${stats.pointsToday.toLocaleString("fr-FR")} pts`} label="Points distribués aujourd'hui" iconBg="rgba(138,79,190,.12)" icon={<svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke={colors.violet} strokeWidth="1.9"><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>} />
        </div>
      </div>

      {/* ---- Chronologie moyenne -------------------------------------------
          La chronologie du détail d'une commande, mais moyennée sur la
          période : elle montre à quelle étape le service perd du temps.
          L'étape la plus longue est mise en avant — c'est celle sur laquelle
          agir. */}
      <StageTimings timings={stats.stageTimings} days={days} />

      {/* Tous les avis reçus : restaurant, service et plats — trois familles
          issues de deux tables distinctes, jusqu'ici invisibles côté owner. */}
      <ReviewsPanel data={reviews} />
    </div>
  );
}

/** Durée moyenne de chaque étape du cycle de vie d'une commande. */
function StageTimings({ timings, days }: { timings: StageTiming[]; days: number }) {
  // La dernière ligne est le total : elle sert de référence, pas de concurrent
  // pour le « plus long ».
  const steps = timings.slice(0, -1);
  const total = timings[timings.length - 1];
  const worst = Math.max(...steps.map((s) => s.avgMin ?? 0));
  const measured = steps.some((s) => s.sample > 0);

  return (
    <div style={{ ...card, padding: 22, marginTop: 20 }}>
      <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", gap: 12, flexWrap: "wrap" }}>
        <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Temps moyen par étape</span>
        <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>
          {total.avgMin != null ? `Service complet : ${fmtMin(total.avgMin)}` : `Sur ${days} jours`}
        </span>
      </div>

      {!measured ? (
        <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 16 }}>
          Aucune commande terminée sur la période — les moyennes apparaîtront dès le premier service.
        </div>
      ) : (
        <div style={{ marginTop: 16, display: "flex", flexDirection: "column", gap: 14 }}>
          {steps.map((s) => {
            const slowest = s.avgMin != null && s.avgMin === worst && worst > 0;
            return (
              <div key={s.label} style={{ display: "flex", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
                <span style={{ width: 9, height: 9, borderRadius: "50%", flex: "none", background: slowest ? colors.brand : colors.success }} />
                <div style={{ flex: "1 1 180px", minWidth: 0 }}>
                  <div style={{ font: "600 13px var(--font)", color: "#1A1520" }}>{s.label}</div>
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 1 }}>
                    {s.hint}
                    {s.sample > 0 && ` · ${s.sample} commande${s.sample > 1 ? "s" : ""}`}
                  </div>
                </div>
                <div style={{ flex: "2 1 120px", height: 8, borderRadius: 4, background: "#F0ECE8", overflow: "hidden", minWidth: 80 }}>
                  <div
                    style={{
                      width: `${worst > 0 ? Math.round(((s.avgMin ?? 0) / worst) * 100) : 0}%`,
                      height: "100%",
                      borderRadius: 4,
                      background: slowest ? colors.brand : colors.success,
                    }}
                  />
                </div>
                <span style={{ font: "700 13px var(--font)", color: slowest ? colors.brand : "#1A1520", width: 62, textAlign: "right", flex: "none" }}>
                  {s.avgMin != null ? fmtMin(s.avgMin) : "—"}
                </span>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

/** 0,8 → « 48 s » ; 4,5 → « 4,5 min » ; 92 → « 1 h 32 ». */
function fmtMin(min: number): string {
  if (min < 1) return `${Math.round(min * 60)} s`;
  if (min < 60) return `${min.toLocaleString("fr-FR")} min`;
  return `${Math.floor(min / 60)} h ${String(Math.round(min % 60)).padStart(2, "0")}`;
}

function DollarIcon({ color }: { color: string }) {
  return <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="2"><path d="M12 1v22M17 5H9.5a3.5 3.5 0 000 7h5a3.5 3.5 0 010 7H6" /></svg>;
}
function ReceiptIcon({ color }: { color: string }) {
  return <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth="1.9"><path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2z" /></svg>;
}

function Kpi({ label, value, sub, subColor, icon, iconBg, iconImg, valueSize = 30 }: { label: string; value: string; sub: string; subColor?: string; icon?: ReactNode; iconBg?: string; iconImg?: string; valueSize?: number }) {
  return (
    <div style={{ ...card, padding: 20 }}>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
        <span style={{ font: "500 13px var(--font)", color: "#9A9299" }}>{label}</span>
        {iconImg ? (
          <div style={{ width: 34, height: 34, borderRadius: 10, overflow: "hidden" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={iconImg} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          </div>
        ) : (
          <div style={{ width: 34, height: 34, borderRadius: 10, background: iconBg, display: "flex", alignItems: "center", justifyContent: "center" }}>{icon}</div>
        )}
      </div>
      <div style={{ font: `800 ${valueSize}px var(--font)`, color: "#1A1520", marginTop: iconImg ? 12 : 10 }}>{value}</div>
      <div style={{ font: "600 12px var(--font)", color: subColor ?? "#9A9299", marginTop: 2 }}>{sub}</div>
    </div>
  );
}

function MiniKpi({ value, label, icon, iconBg }: { value: string; label: string; icon: ReactNode; iconBg: string }) {
  return (
    <div style={{ ...card, flex: 1, padding: "18px 20px", display: "flex", alignItems: "center", gap: 14 }}>
      <div style={{ width: 40, height: 40, borderRadius: 12, background: iconBg, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>{icon}</div>
      <div>
        <div style={{ font: "800 22px var(--font)", color: "#1A1520" }}>{value}</div>
        <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{label}</div>
      </div>
    </div>
  );
}

function Legend({ color, label, value }: { color: string; label: string; value: string }) {
  return (
    <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
      <span style={{ width: 10, height: 10, borderRadius: 3, background: color }} />
      <span style={{ font: "500 12px var(--font)", color: "#5C5560", flex: 1 }}>{label}</span>
      <span style={{ font: "700 12px var(--font)", color: "#1A1520" }}>{value}</span>
    </div>
  );
}
