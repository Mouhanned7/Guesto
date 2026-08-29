import type { ReactNode } from "react";
import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import ReviewsPanel from "@/components/admin/ReviewsPanel";
import { getOwner, getDashboardStats, getAdminReviews, getAdminServers, getServerTotals, getOrdersJournal, getAdminTables, getOrderDetail, getTopProducts, getProductDemand, type StageTiming, type JournalOrder, type AdminTable, type AdminOrderDetail, type ProductDemand } from "@/data/admin";
import { getOrderWorkflow, displayStatus, type OrderStatus } from "@/data/admin";
import OrderPanel from "@/components/admin/OrderPanel";

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

export default async function DashboardPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const days = params.periode === "30" ? 30 : 7;
  // Filtres de la section « Totaux par serveur » — indépendants du reste du
  // dashboard : srv (id serveur), sj (jour précis), sp (période glissante).
  const srvId = typeof params.srv === "string" ? params.srv : "";
  const srvDay = typeof params.sj === "string" ? params.sj : "";
  const srvPeriod = srvDay ? "" : typeof params.sp === "string" ? params.sp : "7";
  // Panneau « commandes d'un serveur » (clic sur une ligne des totaux) :
  // srvd (id serveur), sds (statut), sdj (jour précis), sdp (période),
  // sdt (table), srvo (commande dont le détail est ouvert par-dessus).
  const detailId = typeof params.srvd === "string" ? params.srvd : "";
  const detailStatus = typeof params.sds === "string" ? params.sds : "";
  const detailTable = typeof params.sdt === "string" ? params.sdt : "";
  const detailOrderId = typeof params.srvo === "string" ? params.srvo : "";
  const detailDay = typeof params.sdj === "string" ? params.sdj : "";
  const detailPeriod = detailDay ? "" : typeof params.sdp === "string" ? params.sdp : "7";
  // Section « Produits les plus demandés » : pj (jour précis), pp (période),
  // psrv (serveur), prd (produit dont le détail est ouvert). Les MÊMES filtres
  // servent la liste ET le panneau — un seul jeu, pas deux à tenir d'accord.
  const prdDay = typeof params.pj === "string" ? params.pj : "";
  const prdPeriod = prdDay ? "" : typeof params.pp === "string" ? params.pp : "7";
  const prdServer = typeof params.psrv === "string" ? params.psrv : "";
  const prdOpen = typeof params.prd === "string" ? params.prd : "";
  const prdFilters = {
    serverId: prdServer || undefined,
    day: prdDay || (prdPeriod === "jour" ? new Date().toLocaleDateString("sv-SE") : undefined),
    days: prdPeriod === "7" ? 7 : prdPeriod === "30" ? 30 : undefined,
  };
  const prdLabel = prdDay
    ? "Journée du " + new Date(prdDay + "T12:00:00").toLocaleDateString("fr-FR", { day: "numeric", month: "long" })
    : prdPeriod === "jour"
      ? "Aujourd'hui"
      : prdPeriod === "30"
        ? "30 derniers jours"
        : "7 derniers jours";
  const [owner, stats, reviews, team, serverTotals, detailOrders, roomTables, orderDetail, topProducts, productDemand, workflow] = await Promise.all([
    getOwner(),
    getDashboardStats(days as 7 | 30),
    getAdminReviews(),
    getAdminServers(),
    getServerTotals({
      serverId: srvId || undefined,
      day: srvDay || (srvPeriod === "jour" ? new Date().toLocaleDateString("sv-SE") : undefined),
      days: srvPeriod === "7" ? 7 : srvPeriod === "30" ? 30 : undefined,
    }),
    detailId
      ? getOrdersJournal({
          serverId: detailId,
          status: detailStatus || undefined,
          tableId: detailTable || undefined,
          day: detailDay || (detailPeriod === "jour" ? new Date().toLocaleDateString("sv-SE") : undefined),
          days: detailPeriod === "7" ? 7 : detailPeriod === "30" ? 30 : undefined,
        })
      : Promise.resolve([] as JournalOrder[]),
    // Chargés SEULEMENT quand le panneau est ouvert : le tableau de bord se
    // rend à chaque action, inutile de payer ces lectures le reste du temps.
    detailId ? getAdminTables() : Promise.resolve([] as AdminTable[]),
    detailOrderId ? getOrderDetail(detailOrderId) : Promise.resolve(null as AdminOrderDetail | null),
    getTopProducts(prdFilters, 8),
    prdOpen ? getProductDemand(prdOpen, prdFilters) : Promise.resolve(null as ProductDemand | null),
    // Parcours de commande : le panneau de détail ne doit proposer que les
    // étapes que ce restaurant tient réellement.
    getOrderWorkflow(),
  ]);
  // Liens de la section, en conservant les autres filtres posés.
  const srvHref = (patch: { srv?: string; sj?: string; sp?: string }) => {
    const next = { srv: srvId, sj: srvDay, sp: srvPeriod, ...patch };
    const q = new URLSearchParams();
    if (next.srv) q.set("srv", next.srv);
    if (next.sj) q.set("sj", next.sj);
    else if (next.sp && next.sp !== "7") q.set("sp", next.sp);
    if (params.periode === "30") q.set("periode", "30");
    const qs = q.toString();
    return "/admin" + (qs ? "?" + qs : "") + "#serveurs";
  };
  // Liens du panneau détail — conservent les filtres de la section derrière.
  const srvdHref = (patch: { srvd?: string; sds?: string; sdj?: string; sdp?: string; sdt?: string; srvo?: string }) => {
    // `srvo` n'est PAS repris de l'état courant : changer un filtre referme le
    // détail d'une commande, seul un patch explicite l'ouvre.
    const next = { srvd: detailId, sds: detailStatus, sdj: detailDay, sdp: detailPeriod, sdt: detailTable, srvo: "", ...patch };
    const q = new URLSearchParams();
    if (srvId) q.set("srv", srvId);
    if (srvDay) q.set("sj", srvDay);
    else if (srvPeriod && srvPeriod !== "7") q.set("sp", srvPeriod);
    if (params.periode === "30") q.set("periode", "30");
    if (next.srvd) {
      q.set("srvd", next.srvd);
      if (next.sds) q.set("sds", next.sds);
      if (next.sdt) q.set("sdt", next.sdt);
      if (next.sdj) q.set("sdj", next.sdj);
      else if (next.sdp && next.sdp !== "7") q.set("sdp", next.sdp);
      if (next.srvo) q.set("srvo", next.srvo);
    }
    const qs = q.toString();
    return "/admin" + (qs ? "?" + qs : "") + "#serveurs";
  };
  // Liens de la section « Produits les plus demandés ».
  const prdHref = (patch: { pp?: string; pj?: string; psrv?: string; prd?: string }) => {
    const next = { pp: prdPeriod, pj: prdDay, psrv: prdServer, prd: prdOpen, ...patch };
    const q = new URLSearchParams();
    if (params.periode === "30") q.set("periode", "30");
    if (next.pj) q.set("pj", next.pj);
    else if (next.pp && next.pp !== "7") q.set("pp", next.pp);
    if (next.psrv) q.set("psrv", next.psrv);
    if (next.prd) q.set("prd", next.prd);
    const qs = q.toString();
    return "/admin" + (qs ? "?" + qs : "") + "#produits";
  };
  const prdHidden: Record<string, string> = {};
  if (params.periode === "30") prdHidden.periode = "30";
  if (!prdDay && prdPeriod && prdPeriod !== "7") prdHidden.pp = prdPeriod;
  if (prdServer) prdHidden.psrv = prdServer;
  if (prdOpen) prdHidden.prd = prdOpen;

  // Champs cachés du formulaire « jour précis » du panneau (GET) : tout ce qui
  // doit survivre au submit, sauf sdj que le champ date porte lui-même.
  const panelHidden: Record<string, string> = {};
  if (srvId) panelHidden.srv = srvId;
  if (srvDay) panelHidden.sj = srvDay;
  else if (srvPeriod && srvPeriod !== "7") panelHidden.sp = srvPeriod;
  if (params.periode === "30") panelHidden.periode = "30";
  if (detailId) panelHidden.srvd = detailId;
  if (detailStatus) panelHidden.sds = detailStatus;
  if (detailTable) panelHidden.sdt = detailTable;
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
                Aucune commande prête aujourd&apos;hui.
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
          <MiniKpi value="Coming soon" label="Points de fidélité — bientôt disponible" iconBg="rgba(138,79,190,.12)" icon={<svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke={colors.violet} strokeWidth="1.9"><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>} />
        </div>
      </div>

      {/* ---- Chronologie moyenne -------------------------------------------
          La chronologie du détail d'une commande, mais moyennée sur la
          période : elle montre à quelle étape le service perd du temps.
          L'étape la plus longue est mise en avant — c'est celle sur laquelle
          agir. */}
      <StageTimings timings={stats.stageTimings} days={days} />

      {/* ---- Totaux par serveur --------------------------------------------
          Le journal TOTAL de chaque serveur : commandes, en cours, annulées,
          encaissé — filtrable par période, jour précis et serveur. */}
      <div id="serveurs" style={{ ...card, padding: 22, marginTop: 22 }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap" }}>
          <div>
            <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Totaux par serveur</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
              {srvDay
                ? "Journée du " + new Date(srvDay + "T12:00:00").toLocaleDateString("fr-FR", { day: "numeric", month: "long" })
                : srvPeriod === "jour"
                  ? "Aujourd'hui"
                  : srvPeriod === "30"
                    ? "30 derniers jours"
                    : "7 derniers jours"}
              {srvId ? " · " + (team.find((t) => t.id === srvId)?.name ?? "serveur") : " · toute l'équipe"}
            </div>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}>
            {([["jour", "Aujourd'hui"], ["7", "7 j"], ["30", "30 j"]] as const).map(([value, label]) => (
              <Link key={value} href={srvHref({ sp: value, sj: "" })} style={srvChip(!srvDay && srvPeriod === value)}>
                {label}
              </Link>
            ))}
            {/* Jour précis : formulaire GET — la page reste un composant serveur. */}
            <form method="get" action="/admin" style={{ display: "flex", gap: 6 }}>
              {srvId && <input type="hidden" name="srv" value={srvId} />}
              <input
                type="date"
                name="sj"
                defaultValue={srvDay}
                max={new Date().toLocaleDateString("sv-SE")}
                aria-label="Choisir un jour précis"
                style={{ height: 34, borderRadius: 10, border: "1px solid #E4DFDA", background: srvDay ? "#FCEAE2" : "#fff", color: "#5C5560", font: "600 12px var(--font)", padding: "0 8px" }}
              />
              <button type="submit" style={{ ...srvChip(false), border: "none", cursor: "pointer" }}>OK</button>
            </form>
          </div>
        </div>

        {/* filtre par serveur */}
        <div style={{ display: "flex", gap: 8, flexWrap: "wrap", marginTop: 14 }}>
          <Link href={srvHref({ srv: "" })} style={srvChip(!srvId)}>Tous</Link>
          {team.filter((t) => t.status === "actif").map((t) => (
            <Link key={t.id} href={srvHref({ srv: t.id })} style={srvChip(srvId === t.id)}>
              {t.name.split(" ")[0]}
            </Link>
          ))}
        </div>

        {serverTotals.length === 0 ? (
          <div style={{ padding: "26px 16px", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune commande sur cette période.
          </div>
        ) : (
          <div style={{ marginTop: 16, display: "flex", flexDirection: "column", gap: 8 }}>
            {serverTotals.map((t) => {
              const rowStyle: React.CSSProperties = { display: "flex", alignItems: "center", gap: 12, padding: "10px 12px", borderRadius: 13, background: "#FAF8F6", flexWrap: "wrap", textDecoration: "none" };
              const row = (
                <>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={t.avatar} alt="" style={{ width: 34, height: 34, borderRadius: "50%", objectFit: "cover", flex: "none" }} />
                  <div style={{ flex: "1 1 120px", minWidth: 0, font: "600 13.5px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                    {t.name}
                  </div>
                  <SrvStat label="commandes" value={String(t.orders)} />
                  <SrvStat label="en cours" value={String(t.inProgress)} color={t.inProgress ? colors.info : undefined} />
                  <SrvStat label="annulées" value={String(t.cancelled)} color={t.cancelled ? colors.danger : undefined} />
                  <div style={{ font: "700 14px var(--font)", color: colors.success, minWidth: 92, textAlign: "right" }}>
                    {price(t.revenue)}
                  </div>
                </>
              );
              // Une ligne avec serveur s'ouvre en PANNEAU : toutes ses
              // commandes, détaillées et filtrables.
              return t.serverId ? (
                <Link key={t.serverId} href={srvdHref({ srvd: t.serverId, sds: "", sdj: "", sdp: "7", sdt: "" })} style={rowStyle}>
                  {row}
                </Link>
              ) : (
                <div key="none" style={rowStyle}>
                  {row}
                </div>
              );
            })}
          </div>
        )}
      </div>

      {/* ---- Produits les plus demandés -----------------------------------
          Le « Top produit » du bandeau ne donne qu'un nom : ici le classement
          complet, et le détail de la demande plat par plat. */}
      <div id="produits" style={{ ...card, padding: 22, marginTop: 22 }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap" }}>
          <div>
            <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Produits les plus demandés</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
              {prdLabel}
              {prdServer ? " · " + (team.find((t) => t.id === prdServer)?.name ?? "serveur") : " · toute l'équipe"}
            </div>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}>
            {([["jour", "Aujourd'hui"], ["7", "7 j"], ["30", "30 j"]] as const).map(([value, label]) => (
              <Link key={value} href={prdHref({ pp: value, pj: "" })} style={srvChip(!prdDay && prdPeriod === value)}>
                {label}
              </Link>
            ))}
            <form method="get" action="/admin" style={{ display: "flex", gap: 6 }}>
              {Object.entries(prdHidden).map(([k, v]) => (
                <input key={k} type="hidden" name={k} value={v} />
              ))}
              <input
                type="date"
                name="pj"
                defaultValue={prdDay}
                max={new Date().toLocaleDateString("sv-SE")}
                aria-label="Choisir un jour precis"
                style={{ height: 34, borderRadius: 10, border: "1px solid #E4DFDA", background: prdDay ? "#FCEAE2" : "#fff", color: "#5C5560", font: "600 12px var(--font)", padding: "0 8px" }}
              />
              <button type="submit" style={{ ...srvChip(false), border: "none", cursor: "pointer" }}>OK</button>
            </form>
          </div>
        </div>

        {/* filtre par serveur */}
        <div className="noscroll" style={{ display: "flex", gap: 8, overflowX: "auto", marginTop: 14, paddingBottom: 2 }}>
          <Link href={prdHref({ psrv: "" })} style={{ ...srvChip(!prdServer), flex: "none" }}>Tous</Link>
          {team.filter((t) => t.status === "actif").map((t) => (
            <Link key={t.id} href={prdHref({ psrv: t.id })} style={{ ...srvChip(prdServer === t.id), flex: "none" }}>
              {t.name.split(" ")[0]}
            </Link>
          ))}
        </div>

        {topProducts.length === 0 ? (
          <div style={{ padding: "26px 16px", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune vente sur cette periode.
          </div>
        ) : (
          <div style={{ marginTop: 16, display: "flex", flexDirection: "column", gap: 8 }}>
            {topProducts.map((p, i) => (
              <div key={p.productId || p.name} style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 12px", borderRadius: 13, background: "#FAF8F6", flexWrap: "wrap" }}>
                <span style={{ width: 24, height: 24, borderRadius: 8, background: i === 0 ? colors.brand : "#EFEAE5", color: i === 0 ? "#fff" : "#5C5560", font: "700 12px var(--font)", display: "grid", placeItems: "center", flex: "none" }}>
                  {i + 1}
                </span>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={p.image} alt="" style={{ width: 38, height: 38, borderRadius: 10, objectFit: "cover", flex: "none" }} />
                <div style={{ flex: "1 1 130px", minWidth: 0 }}>
                  <div style={{ font: "600 13.5px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                    {p.name}
                  </div>
                  <div style={{ font: "500 11.5px var(--font)", color: "#9A9299", marginTop: 1 }}>
                    {p.orders} commande{p.orders > 1 ? "s" : ""}
                  </div>
                </div>
                <SrvStat label="vendus" value={String(p.qty)} />
                <div style={{ font: "700 14px var(--font)", color: colors.success, minWidth: 88, textAlign: "right" }}>
                  {price(p.revenue)}
                </div>
                {p.productId && (
                  <Link href={prdHref({ prd: p.productId })} style={{ flex: "none", height: 32, padding: "0 12px", borderRadius: 10, border: "1px solid #E4DFDA", background: "#fff", color: "#1A1520", font: "600 12px var(--font)", display: "inline-flex", alignItems: "center", textDecoration: "none" }}>
                    Plus de detail ›
                  </Link>
                )}
              </div>
            ))}
          </div>
        )}
      </div>

      {/* Tous les avis reçus : restaurant, service et plats — trois familles
          issues de deux tables distinctes, jusqu'ici invisibles côté owner. */}
      <ReviewsPanel data={reviews} />

      {/* ---- Panneau : toutes les commandes d'UN serveur -------------------
          Ouvert au clic sur une ligne des totaux (?srvd=), piloté par l'URL
          comme les autres panneaux — la page reste un composant serveur. */}
      {detailId && (
        <div style={{ position: "fixed", inset: 0, zIndex: 60 }}>
          <Link href={srvdHref({ srvd: "" })} aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.45)" }} />
          <div style={{ position: "absolute", top: 0, right: 0, bottom: 0, width: "min(480px, 100vw)", background: "#fff", boxShadow: "-12px 0 40px rgba(23,19,28,.2)", display: "flex", flexDirection: "column" }}>
            {/* En-tête */}
            <div style={{ padding: "18px 20px 14px", borderBottom: "1px solid #F0EDEA", display: "flex", alignItems: "center", gap: 12 }}>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ font: "700 16px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                  {team.find((t) => t.id === detailId)?.name ?? serverTotals.find((t) => t.serverId === detailId)?.name ?? "Serveur"}
                </div>
                <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
                  {detailOrders.length} commande{detailOrders.length > 1 ? "s" : ""}
                  {" · "}
                  {price(detailOrders.filter((o) => o.statusRaw === "paid").reduce((s, o) => s + o.total, 0))} encaissé
                </div>
              </div>
              <Link href={srvdHref({ srvd: "" })} aria-label="Fermer" style={{ width: 34, height: 34, borderRadius: 10, background: "#F5F3F1", display: "grid", placeItems: "center", color: "#5C5560", font: "700 15px var(--font)", textDecoration: "none" }}>
                ✕
              </Link>
            </div>

            {/* Filtres : période / jour précis, puis statut */}
            <div style={{ padding: "12px 20px", borderBottom: "1px solid #F0EDEA", display: "flex", flexDirection: "column", gap: 8 }}>
              <div style={{ display: "flex", gap: 6, flexWrap: "wrap", alignItems: "center" }}>
                {([["jour", "Aujourd'hui"], ["7", "7 j"], ["30", "30 j"]] as const).map(([value, label]) => (
                  <Link key={value} href={srvdHref({ sdp: value, sdj: "" })} style={srvChip(!detailDay && detailPeriod === value)}>
                    {label}
                  </Link>
                ))}
                {/* Jour précis : formulaire GET, la page reste côté serveur. */}
                <form method="get" action="/admin" style={{ display: "flex", gap: 6 }}>
                  {Object.entries(panelHidden).map(([k, v]) => (
                    <input key={k} type="hidden" name={k} value={v} />
                  ))}
                  <input
                    type="date"
                    name="sdj"
                    defaultValue={detailDay}
                    max={new Date().toLocaleDateString("sv-SE")}
                    aria-label="Choisir un jour précis"
                    style={{ height: 32, borderRadius: 10, border: "1px solid #E4DFDA", background: detailDay ? "#FCEAE2" : "#fff", color: "#5C5560", font: "600 12px var(--font)", padding: "0 8px" }}
                  />
                  <button type="submit" style={{ ...srvChip(false), height: 32, border: "none", cursor: "pointer" }}>OK</button>
                </form>
              </div>
              <div style={{ display: "flex", gap: 6, flexWrap: "wrap" }}>
                {([["", "Toutes"], ["confirmed", "Confirmées"], ["preparing", "En préparation"], ["served", "Prêtes"], ["paid", "Payées"], ["cancelled", "Annulées"]] as const).map(([value, label]) => (
                  <Link key={value || "all"} href={srvdHref({ sds: value })} style={{ ...srvChip(detailStatus === value), height: 30, padding: "0 11px" }}>
                    {label}
                  </Link>
                ))}
              </div>
              {/* Filtre par TABLE — rangée défilante : une salle peut compter
                  vingt tables, elles ne tiennent pas sur trois lignes. */}
              {roomTables.length > 0 && (
                <div className="noscroll" style={{ display: "flex", gap: 6, overflowX: "auto", paddingBottom: 2 }}>
                  <Link href={srvdHref({ sdt: "" })} style={{ ...srvChip(!detailTable), height: 30, padding: "0 11px", flex: "none" }}>
                    Toutes les tables
                  </Link>
                  {roomTables.map((t) => (
                    <Link key={t.id} href={srvdHref({ sdt: t.id })} style={{ ...srvChip(detailTable === t.id), height: 30, padding: "0 11px", flex: "none" }}>
                      {t.label}
                    </Link>
                  ))}
                </div>
              )}
            </div>

            {/* Les commandes, détaillées produit par produit */}
            <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "14px 20px 20px", display: "flex", flexDirection: "column", gap: 10 }}>
              {detailOrders.length === 0 && (
                <div style={{ padding: "36px 12px", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
                  Aucune commande pour ces filtres.
                </div>
              )}
              {detailOrders.map((o) => (
                <Link
                  key={o.id}
                  href={srvdHref({ srvo: o.id })}
                  style={{ display: "block", borderRadius: 13, background: "#FAF8F6", padding: "12px 14px", textDecoration: "none" }}
                >
                  <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                    <div style={{ font: "700 13.5px var(--font)", color: "#1A1520" }}>#{o.number}</div>
                    <div style={{ font: "500 11.5px var(--font)", color: "#9A9299" }}>
                      Table {o.table} · {o.date} {o.time}
                    </div>
                    <div style={{ marginLeft: "auto", font: "700 11px var(--font)", color: o.statusRaw === "cancelled" ? colors.danger : o.statusRaw === "paid" || o.statusRaw === "served" ? colors.success : colors.info, background: "#fff", borderRadius: 8, padding: "3px 8px" }}>
                      {displayStatus(o.status as OrderStatus, workflow)}
                    </div>
                  </div>
                  <div style={{ marginTop: 8, display: "flex", flexDirection: "column", gap: 4 }}>
                    {o.items.map((it, i) => (
                      <div key={i} style={{ display: "flex", gap: 8, font: "500 12px var(--font)", color: "#5C5560" }}>
                        <span style={{ flex: 1, minWidth: 0, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                          {it.qty} × {it.name}
                          {it.note ? ` (${it.note})` : ""}
                        </span>
                        <span style={{ color: "#1A1520", fontWeight: 600 }}>{price(it.price * it.qty)}</span>
                      </div>
                    ))}
                  </div>
                  <div style={{ marginTop: 8, display: "flex", justifyContent: "space-between", font: "700 13px var(--font)", color: "#1A1520" }}>
                    <span>Total</span>
                    <span style={{ color: o.statusRaw === "cancelled" ? colors.danger : colors.success }}>{price(o.total)}</span>
                  </div>
                </Link>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* ---- Demande d'UN produit : courbe, serveurs, totaux --------------- */}
      {productDemand && (
        <div style={{ position: "fixed", inset: 0, zIndex: 60 }}>
          <Link href={prdHref({ prd: "" })} aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.45)" }} />
          <div style={{ position: "absolute", top: 0, right: 0, bottom: 0, width: "min(520px, 100vw)", background: "#fff", boxShadow: "-12px 0 40px rgba(23,19,28,.2)", display: "flex", flexDirection: "column" }}>
            <div style={{ padding: "18px 20px 14px", borderBottom: "1px solid #F0EDEA", display: "flex", alignItems: "center", gap: 12 }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={productDemand.image} alt="" style={{ width: 46, height: 46, borderRadius: 12, objectFit: "cover", flex: "none" }} />
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ font: "700 16px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                  {productDemand.name}
                </div>
                <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>{prdLabel}</div>
              </div>
              <Link href={prdHref({ prd: "" })} aria-label="Fermer" style={{ width: 34, height: 34, borderRadius: 10, background: "#F5F3F1", display: "grid", placeItems: "center", color: "#5C5560", font: "700 15px var(--font)", textDecoration: "none" }}>
                ✕
              </Link>
            </div>

            {/* Filtres — les mêmes que la section, atteignables panneau ouvert */}
            <div style={{ padding: "12px 20px", borderBottom: "1px solid #F0EDEA", display: "flex", flexDirection: "column", gap: 8 }}>
              <div style={{ display: "flex", gap: 6, flexWrap: "wrap", alignItems: "center" }}>
                {([["jour", "Aujourd'hui"], ["7", "7 j"], ["30", "30 j"]] as const).map(([value, label]) => (
                  <Link key={value} href={prdHref({ pp: value, pj: "" })} style={{ ...srvChip(!prdDay && prdPeriod === value), height: 30, padding: "0 11px" }}>
                    {label}
                  </Link>
                ))}
                <form method="get" action="/admin" style={{ display: "flex", gap: 6 }}>
                  {Object.entries(prdHidden).map(([k, v]) => (
                    <input key={k} type="hidden" name={k} value={v} />
                  ))}
                  <input
                    type="date"
                    name="pj"
                    defaultValue={prdDay}
                    max={new Date().toLocaleDateString("sv-SE")}
                    aria-label="Choisir un jour precis"
                    style={{ height: 30, borderRadius: 10, border: "1px solid #E4DFDA", background: prdDay ? "#FCEAE2" : "#fff", color: "#5C5560", font: "600 12px var(--font)", padding: "0 8px" }}
                  />
                  <button type="submit" style={{ ...srvChip(false), height: 30, padding: "0 11px", border: "none", cursor: "pointer" }}>OK</button>
                </form>
              </div>
              <div className="noscroll" style={{ display: "flex", gap: 6, overflowX: "auto", paddingBottom: 2 }}>
                <Link href={prdHref({ psrv: "" })} style={{ ...srvChip(!prdServer), height: 30, padding: "0 11px", flex: "none" }}>Tous</Link>
                {team.filter((t) => t.status === "actif").map((t) => (
                  <Link key={t.id} href={prdHref({ psrv: t.id })} style={{ ...srvChip(prdServer === t.id), height: 30, padding: "0 11px", flex: "none" }}>
                    {t.name.split(" ")[0]}
                  </Link>
                ))}
              </div>
            </div>

            <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "16px 20px 22px" }}>
              {/* Trois chiffres, dans l'ordre où on se les demande */}
              <div style={{ display: "grid", gridTemplateColumns: "repeat(3, minmax(0,1fr))", gap: 10 }}>
                <PrdStat label="vendus" value={String(productDemand.qty)} color={colors.brand} />
                <PrdStat label="commandes" value={String(productDemand.orders)} color={colors.info} />
                <PrdStat label="chiffre" value={price(productDemand.revenue)} color={colors.success} />
              </div>

              {/* Courbe de la demande — mêmes barres que le graphique des ventes */}
              <div style={{ font: "700 13px var(--font)", color: "#1A1520", margin: "20px 0 10px" }}>
                {prdDay ? "Par heure" : "Par jour"}
              </div>
              <div style={{ display: "flex", alignItems: "flex-end", gap: 6, height: 170, padding: "0 2px" }}>
                {productDemand.perDay.map((b, i) => (
                  <div key={`${b.label}-${i}`} style={{ flex: 1, minWidth: 0, display: "flex", flexDirection: "column", alignItems: "center", gap: 8 }} title={`${b.qty} vendus`}>
                    <span style={{ font: "700 10.5px var(--font)", color: b.qty ? "#5C5560" : "transparent" }}>{b.qty}</span>
                    <div style={{ width: "100%", height: b.h, background: b.hot ? colors.brand : "#F0DED4", borderRadius: 8 }} />
                    <span style={{ font: "500 10.5px var(--font)", color: "#B0A8AE", whiteSpace: "nowrap", overflow: "hidden" }}>{b.label}</span>
                  </div>
                ))}
              </div>

              {/* Qui le sert — un même plat ne part pas au même rythme partout */}
              <div style={{ font: "700 13px var(--font)", color: "#1A1520", margin: "22px 0 10px" }}>Par serveur</div>
              <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                {productDemand.perServer.map((s) => (
                  <div key={s.name} style={{ display: "flex", alignItems: "center", gap: 10 }}>
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={s.avatar} alt="" style={{ width: 30, height: 30, borderRadius: "50%", objectFit: "cover", flex: "none" }} />
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div style={{ display: "flex", justifyContent: "space-between", gap: 8, font: "600 12.5px var(--font)", color: "#1A1520" }}>
                        <span style={{ overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>{s.name}</span>
                        <span style={{ flex: "none", color: "#5C5560" }}>{s.qty}</span>
                      </div>
                      <div style={{ height: 7, borderRadius: 4, background: "#F0EDEA", marginTop: 5, overflow: "hidden" }}>
                        <div style={{ width: `${s.pct}%`, height: "100%", background: colors.brand, borderRadius: 4 }} />
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Détail complet d'une commande, PAR-DESSUS le panneau du serveur —
          le même composant que /admin/commandes et /admin/tables, avec ses
          actions. Rendu après, donc au-dessus à z-index égal. */}
      {orderDetail && <OrderPanel detail={orderDetail} closeHref={srvdHref({ srvo: "" })} workflow={workflow} />}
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

/** Pastille de filtre de la section « Totaux par serveur ». */
const srvChip = (active: boolean): React.CSSProperties => ({
  display: "inline-flex",
  alignItems: "center",
  padding: "0 13px",
  height: 34,
  borderRadius: 10,
  background: active ? colors.brand : "#F5F3F1",
  color: active ? "#fff" : "#5C5560",
  font: "600 12px var(--font)",
  whiteSpace: "nowrap",
});

/** Compteur compact d'une ligne serveur. */
function SrvStat({ label, value, color }: { label: string; value: string; color?: string }) {
  return (
    <div style={{ textAlign: "center", minWidth: 72 }}>
      <div style={{ font: "700 14px var(--font)", color: color ?? "#1A1520" }}>{value}</div>
      <div style={{ font: "500 10.5px var(--font)", color: "#9A9299" }}>{label}</div>
    </div>
  );
}

/** Tuile de chiffre du panneau « demande d'un produit ». */
function PrdStat({ label, value, color }: { label: string; value: string; color: string }) {
  return (
    <div style={{ padding: "12px 10px", borderRadius: 13, background: "#FAF8F6", textAlign: "center" }}>
      <div style={{ font: "700 17px var(--font)", color }}>{value}</div>
      <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>{label}</div>
    </div>
  );
}
