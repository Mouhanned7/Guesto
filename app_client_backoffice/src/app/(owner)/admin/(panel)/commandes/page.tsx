import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { getAdminServers, getOrdersJournal } from "@/data/admin";
import { ORDER_STATUS_COLORS, PAYMENT_COLORS } from "@/components/admin/OrderPanel";
import { advanceOrder, cancelOrder, settleCashOrder } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";

/** Gabarit commun des boutons d'action d'une commande. */
const actionBtn: React.CSSProperties = {
  display: "inline-flex",
  alignItems: "center",
  height: 34,
  padding: "0 14px",
  borderRadius: 10,
  font: "600 12.5px var(--font)",
  whiteSpace: "nowrap",
};

/**
 * Filtres de statut proposés (statut brut → libellé).
 *
 * « À confirmer » n'y figure pas : ces commandes attendent la validation du
 * serveur EN SALLE et ne sont pas encore descendues en cuisine. Le journal ne
 * les affiche plus, un filtre les concernant ne renverrait donc rien.
 */
const STATUS_FILTERS: [string, string][] = [
  ["confirmed", "Confirmées"],
  ["preparing", "En préparation"],
  ["served", "Servies"],
  ["paid", "Payées"],
  ["cancelled", "Annulées"],
];

/**
 * Étape suivante du cycle, par statut courant, avec le libellé de son bouton.
 * `null` = état terminal, aucune action.
 *
 * L'ordre est celui du trigger `enforce_order_transition` : la base refuse
 * tout saut d'étape, l'interface ne fait que proposer la seule transition
 * légale.
 */
const NEXT_STEP: Record<string, { to: string; label: string } | null> = {
  confirmed: { to: "preparing", label: "Mettre en préparation" },
  preparing: { to: "served", label: "Marquer servie" },
  served: null, // l'encaissement a son propre bouton (paiement enregistré)
  paid: null,
  cancelled: null,
};

/**
 * Journal des commandes : TOUTES les commandes du restaurant, filtrables par
 * SERVEUR et par statut, chaque commande listant ses produits. Vue « qui a
 * servi quoi » — complémentaire du plan de salle organisé par table.
 */
export default async function OrdersJournalPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const serverId = typeof params.serveur === "string" ? params.serveur : "";
  const status = typeof params.statut === "string" ? params.statut : "";
  // Date précise (AAAA-MM-JJ) — prime sur la période glissante.
  const date = typeof params.date === "string" ? params.date : "";
  // Période : "jour" (aujourd'hui), "7" ou "30" (jours glissants).
  const periode = date ? "" : typeof params.periode === "string" ? params.periode : "";

  const todayIso = new Date().toLocaleDateString("sv-SE"); // AAAA-MM-JJ local
  const day = date || (periode === "jour" ? todayIso : "");
  const days = periode === "7" ? 7 : periode === "30" ? 30 : undefined;

  const [orders, servers] = await Promise.all([
    getOrdersJournal({
      serverId: serverId || undefined,
      status: status || undefined,
      day: day || undefined,
      days,
    }),
    getAdminServers(),
  ]);
  const team = servers.filter((s) => s.status === "actif");

  const href = (patch: { serveur?: string; statut?: string; periode?: string; date?: string }) => {
    const next = { serveur: serverId, statut: status, periode, date, ...patch };
    const q = new URLSearchParams();
    if (next.serveur) q.set("serveur", next.serveur);
    if (next.statut) q.set("statut", next.statut);
    if (next.date) q.set("date", next.date);
    else if (next.periode) q.set("periode", next.periode);
    const s = q.toString();
    return `/admin/commandes${s ? `?${s}` : ""}`;
  };

  const pill = (active: boolean): React.CSSProperties => ({
    display: "inline-flex",
    alignItems: "center",
    gap: 7,
    padding: "0 14px",
    height: 36,
    borderRadius: 11,
    background: active ? colors.brand : "#fff",
    color: active ? "#fff" : "#5C5560",
    font: "600 12.5px var(--font)",
    whiteSpace: "nowrap",
    boxShadow: active ? "0 8px 18px rgba(244,104,46,.28)" : "0 4px 12px rgba(23,19,28,.05)",
  });

  return (
    <div>
      <RealtimeRefresher tables={["orders", "order_items", "payments"]} />
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Commandes</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        {orders.length} commande{orders.length > 1 ? "s" : ""} · filtrez par serveur et par statut
      </div>

      {/* ---- Filtre par SERVEUR ------------------------------------------- */}
      <div className="admin-scroll-x" style={{ display: "flex", gap: 9, marginTop: 18, flexWrap: "wrap" }}>
        <Link href={href({ serveur: "" })} style={pill(!serverId)}>Tous les serveurs</Link>
        {team.map((s) => (
          <Link key={s.id} href={href({ serveur: s.id })} style={pill(serverId === s.id)}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={s.avatar} alt="" style={{ width: 22, height: 22, borderRadius: "50%", objectFit: "cover" }} />
            {s.name}
          </Link>
        ))}
      </div>

      {/* ---- Filtre par STATUT -------------------------------------------- */}
      <div className="admin-scroll-x" style={{ display: "flex", gap: 9, marginTop: 10, flexWrap: "wrap" }}>
        <Link href={href({ statut: "" })} style={pill(!status)}>Tous les statuts</Link>
        {STATUS_FILTERS.map(([raw, label]) => (
          <Link key={raw} href={href({ statut: raw })} style={pill(status === raw)}>
            {label}
          </Link>
        ))}
      </div>

      {/* ---- Filtre par DATE / PÉRIODE ------------------------------------ */}
      <div className="admin-scroll-x" style={{ display: "flex", gap: 9, marginTop: 10, flexWrap: "wrap", alignItems: "center" }}>
        <Link href={href({ periode: "", date: "" })} style={pill(!periode && !date)}>Toutes les dates</Link>
        <Link href={href({ periode: "jour", date: "" })} style={pill(periode === "jour")}>Aujourd&apos;hui</Link>
        <Link href={href({ periode: "7", date: "" })} style={pill(periode === "7")}>7 derniers jours</Link>
        <Link href={href({ periode: "30", date: "" })} style={pill(periode === "30")}>30 derniers jours</Link>
        {/* Jour précis : formulaire GET simple — les autres filtres sont
            conservés via les champs cachés, aucun JavaScript nécessaire. */}
        <form method="get" style={{ display: "inline-flex", alignItems: "center", gap: 7 }}>
          {serverId && <input type="hidden" name="serveur" value={serverId} />}
          {status && <input type="hidden" name="statut" value={status} />}
          <input
            type="date"
            name="date"
            defaultValue={date}
            max={todayIso}
            aria-label="Filtrer par jour précis"
            style={{ height: 36, borderRadius: 11, border: "1px solid #E4DFDA", background: date ? "#FCEAE2" : "#fff", color: "#5C5560", font: "600 12.5px var(--font)", padding: "0 10px" }}
          />
          <button type="submit" style={{ ...pill(!!date), border: "none", cursor: "pointer" }}>OK</button>
          {date && (
            <Link href={href({ date: "" })} title="Effacer la date" style={pill(false)}>✕</Link>
          )}
        </form>
      </div>

      {/* ---- Liste -------------------------------------------------------- */}
      {orders.length === 0 ? (
        <div style={{ marginTop: 20, padding: "34px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
          Aucune commande ne correspond à ces filtres.
        </div>
      ) : (
        <div style={{ display: "flex", flexDirection: "column", gap: 12, marginTop: 20 }}>
          {orders.map((o) => {
            const st = ORDER_STATUS_COLORS[o.status as keyof typeof ORDER_STATUS_COLORS];
            const pay = PAYMENT_COLORS[o.payment as keyof typeof PAYMENT_COLORS];
            const next = NEXT_STEP[o.statusRaw];
            const detailHref = o.tableId
              ? `/admin/tables?table=${o.tableId}&commande=${o.id}`
              : "/admin/tables";
            return (
              // La carte n'est PLUS un lien : un <form> imbriqué dans un <a>
              // est invalide, et le moindre clic sur un bouton d'action aurait
              // déclenché la navigation. Le lien vers le détail est explicite.
              <div
                key={o.id}
                style={{ background: "#fff", borderRadius: 16, padding: "14px 16px", boxShadow: "0 8px 22px rgba(23,19,28,.05)" }}
              >
                <div style={{ display: "flex", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
                  <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>#{o.number || "—"}</span>
                  <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>Table {o.table.replace(/^T/, "")}</span>
                  <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>{o.date} · {o.time}</span>
                  <span style={{ display: "inline-flex", alignItems: "center", gap: 7, marginLeft: "auto" }}>
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={o.serverAvatar} alt="" style={{ width: 24, height: 24, borderRadius: "50%", objectFit: "cover" }} />
                    <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>{o.server}</span>
                  </span>
                  {st && <span style={{ padding: "3px 9px", borderRadius: 9, background: st.bg, color: st.fg, font: "600 11px var(--font)", textTransform: "capitalize" }}>{o.status}</span>}
                  {pay && <span style={{ padding: "3px 9px", borderRadius: 9, background: pay.bg, color: pay.fg, font: "600 11px var(--font)", textTransform: "capitalize" }}>{o.payment}</span>}
                  <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{price(o.total)}</span>
                </div>
                {/* Produits AVEC LEUR PHOTO — en cuisine, on reconnaît un plat
                    à son image bien plus vite qu'à son nom lu dans une liste. */}
                {o.items.length > 0 && (
                  <div style={{ display: "flex", gap: 8, flexWrap: "wrap", marginTop: 12 }}>
                    {o.items.map((it, i) => (
                      <span
                        key={i}
                        style={{ display: "inline-flex", alignItems: "center", gap: 8, padding: "5px 12px 5px 5px", borderRadius: 11, background: "#F5F3F1" }}
                      >
                        {/* eslint-disable-next-line @next/next/no-img-element */}
                        <img
                          src={it.image}
                          alt=""
                          loading="lazy"
                          style={{ width: 34, height: 34, borderRadius: 8, objectFit: "cover", flex: "none" }}
                        />
                        <span style={{ font: "600 12.5px var(--font)", color: "#1A1520" }}>
                          <b style={{ color: colors.brand }}>{it.qty}×</b> {it.name}
                        </span>
                      </span>
                    ))}
                  </div>
                )}

                {/* ---- Actions : la cuisine fait avancer la commande d'ici,
                        sans passer par le plan de salle. Une seule transition
                        est proposée — celle qu'autorise la base. ---- */}
                <div style={{ display: "flex", alignItems: "center", gap: 9, flexWrap: "wrap", marginTop: 13, paddingTop: 12, borderTop: "1px solid #F0ECE8" }}>
                  <Link href={detailHref} style={{ ...actionBtn, background: "#fff", border: "1px solid #E4DFDA", color: "#5C5560" }}>
                    Voir le détail
                  </Link>

                  {next && (
                    <form action={advanceOrder}>
                      <input type="hidden" name="id" value={o.id} />
                      <input type="hidden" name="next" value={next.to} />
                      <button type="submit" style={{ ...actionBtn, background: colors.brand, color: "#fff", border: "none", cursor: "pointer" }}>
                        {next.label}
                      </button>
                    </form>
                  )}

                  {/* Encaissement : uniquement une commande SERVIE et non réglée.
                      L'action enregistre le paiement espèces puis clôt la table. */}
                  {o.statusRaw === "served" && o.payment !== "payée" && (
                    <form action={settleCashOrder}>
                      <input type="hidden" name="id" value={o.id} />
                      <button type="submit" style={{ ...actionBtn, background: "#1F9D5B", color: "#fff", border: "none", cursor: "pointer" }}>
                        Encaisser {price(o.total)}
                      </button>
                    </form>
                  )}

                  {/* Annulation possible tant que rien n'est encaissé. */}
                  {o.statusRaw !== "paid" && o.statusRaw !== "cancelled" && (
                    <form action={cancelOrder} style={{ marginLeft: "auto" }}>
                      <input type="hidden" name="id" value={o.id} />
                      <button type="submit" style={{ ...actionBtn, background: "#fff", border: "1px solid #D6454544", color: colors.danger, cursor: "pointer" }}>
                        Annuler
                      </button>
                    </form>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
