import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { getAdminServers, getAdminTables, getOrderDetail, getOrdersJournal } from "@/data/admin";
import OrderPanel, { ORDER_STATUS_COLORS, PAYMENT_COLORS } from "@/components/admin/OrderPanel";
import { advanceOrder, cancelOrder, settleCashOrder } from "@/lib/admin-actions";
import { getOrderWorkflow, displayStatus, nextManualStep, readyToCash, type OrderStatus, type OrderWorkflow } from "@/data/admin";
import SubmitButton from "@/components/ui/SubmitButton";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";

/**
 * Gabarit commun des boutons d'action d'une commande.
 *
 * 46 px de haut : c'est un écran de service, manipulé debout, souvent sur une
 * tablette et parfois avec les mains occupées. 34 px se ratait une fois sur
 * trois — la cible tactile recommandée est de 44 px minimum.
 */
const actionBtn: React.CSSProperties = {
  display: "inline-flex",
  alignItems: "center",
  justifyContent: "center",
  gap: 8,
  minHeight: 46,
  padding: "0 20px",
  borderRadius: 13,
  font: "700 14px var(--font)",
  whiteSpace: "nowrap",
};

/**
 * Filtres de statut proposés (statut brut → libellé).
 *
 * « À confirmer » n'y figure pas : ces commandes attendent la validation du
 * serveur EN SALLE et ne sont pas encore descendues en cuisine. Le journal ne
 * les affiche plus, un filtre les concernant ne renverrait donc rien.
 */
const statusFilters = (workflow: OrderWorkflow): [string, string][] => [
  ["confirmed", "Confirmées"],
  // Une étape retirée ne figure pas dans les filtres : elle ne renverrait
  // jamais rien, tout en annonçant une étape que ce restaurant a supprimée.
  ...(workflow.skipPreparing
    ? []
    : ([
        ["preparing", workflow.skipReady ? "À encaisser" : "En préparation"],
      ] as [string, string][])),
  ...(workflow.skipReady ? [] : ([["served", "Prêtes"]] as [string, string][])),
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
  // Détail ouvert par-dessus la liste, SANS quitter la page : les filtres
  // restent posés, et fermer le panneau rend la liste telle qu'on l'a laissée.
  const detailId = typeof params.commande === "string" ? params.commande : "";

  const todayIso = new Date().toLocaleDateString("sv-SE"); // AAAA-MM-JJ local
  const day = date || (periode === "jour" ? todayIso : "");
  const days = periode === "7" ? 7 : periode === "30" ? 30 : undefined;

  // Pagination « Afficher plus » : 50 lignes, puis ?n=100, ?n=150…
  // On lit UNE ligne de plus que demandé : si elle existe, il reste du
  // journal à charger et le bouton s'affiche.
  const shown = Math.min(500, Math.max(50, Number(params.n) || 50));

  const [fetched, servers, detail, salle] = await Promise.all([
    getOrdersJournal({
      serverId: serverId || undefined,
      status: status || undefined,
      day: day || undefined,
      days,
      limit: shown + 1,
    }),
    getAdminServers(),
    detailId ? getOrderDetail(detailId) : Promise.resolve(null),
    // La salle n'est chargée QUE pour le panneau de détail (déplacement d'une
    // commande). Sans détail ouvert, on ne paie pas la requête.
    detailId ? getAdminTables() : Promise.resolve([]),
  ]);
  const workflow = await getOrderWorkflow();
  // Candidates au REGROUPEMENT : les commandes encore vivantes, autres que
  // celle qu'on regarde. Une commande payée ou annulée n'a plus rien à
  // rattacher, et la fonction SQL la refuserait de toute façon.
  const aRegrouper = detail
    ? fetched
        .filter((o) => o.id !== detail.id && !["paid", "cancelled"].includes(o.statusRaw))
        .map((o) => ({ id: o.id, libelle: `#${o.number} · ${o.table} · ${o.total.toFixed(3)} DT` }))
    : [];

  const hasMore = fetched.length > shown;
  const orders = fetched.slice(0, shown);
  const team = servers.filter((s) => s.status === "actif");

  /**
   * Une commande « à traiter » = il reste un geste à poser dessus : la faire
   * avancer d'une étape, ou l'encaisser. Payées et annulées n'attendent plus
   * rien de personne.
   */
  const cashable = (o: { statusRaw: string; payment: string }) =>
    o.payment !== "payée" && readyToCash(o.statusRaw, workflow);

  const toDo = (o: (typeof orders)[number]) =>
    Boolean(nextManualStep(o.statusRaw, workflow)) || cashable(o);

  // Ce qui attend une action remonte TOUJOURS en tête : sans ce tri, une
  // commande à mettre en préparation se retrouve enterrée sous les commandes
  // payées de la soirée, et personne ne la voit. `sort` est stable — à égalité,
  // l'ordre chronologique renvoyé par la base est conservé.
  const journal = [...orders].sort((a, b) => Number(toDo(b)) - Number(toDo(a)));
  const pendingCount = orders.filter(toDo).length;

  const href = (patch: { serveur?: string; statut?: string; periode?: string; date?: string; commande?: string }) => {
    // `commande` n'est PAS repris de l'état courant : changer un filtre ferme
    // le détail, seul un patch explicite l'ouvre.
    const next = { serveur: serverId, statut: status, periode, date, commande: "", ...patch };
    const q = new URLSearchParams();
    if (next.serveur) q.set("serveur", next.serveur);
    if (next.statut) q.set("statut", next.statut);
    if (next.date) q.set("date", next.date);
    else if (next.periode) q.set("periode", next.periode);
    if (next.commande) q.set("commande", next.commande);
    const s = q.toString();
    return `/admin/commandes${s ? `?${s}` : ""}`;
  };

  // Combien de filtres sont posés — sert au compteur du bouton et décide si le
  // panneau s'ouvre d'office.
  // Plage par défaut de l'export comptable : le mois en cours. C'est la
  // maille dont un comptable a besoin, et elle évite d'ouvrir un sélecteur
  // de dates pour le cas le plus fréquent.
  const moisDebut = new Date();
  moisDebut.setDate(1);
  const exportDu = moisDebut.toLocaleDateString("sv-SE");
  const exportAu = todayIso;

  const activeCount = [serverId, status, date || periode].filter(Boolean).length;
  const hasFilter = activeCount > 0;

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
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 16, flexWrap: "wrap" }}>
        <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Commandes</div>

        {/* ---- EXPORT COMPTABLE ------------------------------------------
            Un `<form method="get">` vers la route d'export : aucun JavaScript,
            la page reste un composant serveur, et le navigateur télécharge le
            fichier lui-même. Le CSV est généré à la demande depuis la base et
            n'est stocké nulle part — il n'y a rien à purger, rien à faire
            grossir sur le disque. */}
        <form
          method="get"
          action="/admin/commandes/export"
          style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}
        >
          <label htmlFor="export-du" style={{ font: "600 11.5px var(--font)", color: "#9A9299" }}>
            Export du
          </label>
          <input
            id="export-du"
            type="date"
            name="du"
            defaultValue={exportDu}
            style={{ height: 36, borderRadius: 10, border: "1px solid #E4DFDA", background: "#fff", padding: "0 10px", font: "600 12px var(--font)", color: "#5C5560" }}
          />
          <label htmlFor="export-au" style={{ font: "600 11.5px var(--font)", color: "#9A9299" }}>
            au
          </label>
          <input
            id="export-au"
            type="date"
            name="au"
            defaultValue={exportAu}
            style={{ height: 36, borderRadius: 10, border: "1px solid #E4DFDA", background: "#fff", padding: "0 10px", font: "600 12px var(--font)", color: "#5C5560" }}
          />
          <button
            type="submit"
            title="Une ligne par article vendu, ouvrable directement dans Excel"
            style={{ display: "inline-flex", alignItems: "center", gap: 7, height: 36, padding: "0 14px", borderRadius: 11, border: "none", background: "#fff", color: "#5C5560", font: "700 12px var(--font)", cursor: "pointer", boxShadow: "0 4px 12px rgba(23,19,28,.05)" }}
          >
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
              <path d="M21 15v4a2 2 0 01-2 2H5a2 2 0 01-2-2v-4M7 10l5 5 5-5M12 15V3" />
            </svg>
            Exporter en CSV
          </button>
        </form>
      </div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        {orders.length}
        {hasMore ? "+" : ""} commande{orders.length > 1 ? "s" : ""}
        {pendingCount > 0 && (
          <>
            {" · "}
            <b style={{ color: colors.brand }}>
              {pendingCount} à traiter, en tête de liste
            </b>
          </>
        )}
        {" · filtrez par serveur et par statut"}
      </div>

      {/* ---- Filtres, repliés par défaut ----------------------------------
          Trois rangées de pastilles poussaient les commandes sous la ligne de
          flottaison : on ouvrait la page pour voir des filtres, pas le travail
          à faire. `<details>` plutôt qu'un état React — la page reste un
          composant serveur, aucun JavaScript n'est nécessaire.

          Ouvert d'office SI un filtre est actif : sinon on verrait une liste
          incomplète sans comprendre pourquoi. */}
      <details open={hasFilter} style={{ marginTop: 18 }}>
        <summary
          style={{
            display: "inline-flex",
            alignItems: "center",
            gap: 9,
            height: 42,
            padding: "0 16px",
            borderRadius: 12,
            border: "1px solid #E4DFDA",
            background: hasFilter ? "#FCEAE2" : "#fff",
            color: hasFilter ? colors.brand : "#5C5560",
            font: "600 13px var(--font)",
            cursor: "pointer",
            listStyle: "none",
            userSelect: "none",
          }}
        >
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round">
            <path d="M3 5h18M6 12h12M10 19h4" />
          </svg>
          Filtres
          {activeCount > 0 && (
            <span style={{ display: "inline-grid", placeItems: "center", minWidth: 20, height: 20, padding: "0 6px", borderRadius: 10, background: colors.brand, color: "#fff", font: "700 11px var(--font)" }}>
              {activeCount}
            </span>
          )}
          <span aria-hidden="true" style={{ font: "700 11px var(--font)", opacity: 0.6 }}>▾</span>
        </summary>

      {/* ---- Filtre par SERVEUR ------------------------------------------- */}
      <div className="admin-scroll-x" style={{ display: "flex", gap: 9, marginTop: 14, flexWrap: "wrap" }}>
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
        {statusFilters(workflow).map(([raw, label]) => (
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

        {/* Sortie rapide : sans ce bouton, revenir à la liste complète
            demandait de remettre trois filtres à « Tous » un par un. */}
        {hasFilter && (
          <Link
            href="/admin/commandes"
            style={{ ...pill(false), color: colors.danger, border: `1px solid ${colors.danger}33` }}
          >
            Effacer les filtres
          </Link>
        )}
      </div>
      </details>

      {/* ---- Liste -------------------------------------------------------- */}
      {orders.length === 0 ? (
        <div style={{ marginTop: 20, padding: "34px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
          Aucune commande ne correspond à ces filtres.
        </div>
      ) : (
        <div style={{ display: "flex", flexDirection: "column", gap: 12, marginTop: 20 }}>
          {journal.map((o) => {
            // Le libellé suit le parcours du restaurant : sans étape
            // « Prête », une commande en préparation s'annonce « à encaisser »
            // — c'est justement ce que propose son bouton.
            const statut = displayStatus(o.status as OrderStatus, workflow);
            const st = ORDER_STATUS_COLORS[statut];
            const pay = PAYMENT_COLORS[o.payment as keyof typeof PAYMENT_COLORS];
            const next = nextManualStep(o.statusRaw, workflow);
            // Encaissement : une commande SERVIE et non réglée — ou, si le
            // restaurant a retiré l'étape « Prête », dès la préparation.
            const canCash = cashable(o);
            // Le détail s'ouvre ICI. Il renvoyait vers le plan de salle, ce qui
            // faisait perdre la place dans le journal et les filtres posés.
            const detailHref = href({ commande: o.id });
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
                  {st && <span style={{ padding: "3px 9px", borderRadius: 9, background: st.bg, color: st.fg, font: "600 11px var(--font)", textTransform: "capitalize" }}>{statut}</span>}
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

                {/* Commentaire du client : la cuisine doit le voir AVANT de
                    lancer la préparation — c'est souvent une allergie. */}
                {o.note && (
                  <div style={{ marginTop: 10, padding: "9px 13px", borderRadius: 11, background: "#FFF6EC", font: "500 12.5px/1.5 var(--font)", color: "#8a5a1c" }}>
                    💬 <b style={{ font: "700 12.5px var(--font)" }}>Client :</b> {o.note}
                  </div>
                )}

                {/* ---- Actions : la cuisine fait avancer la commande d'ici,
                        sans passer par le plan de salle. Une seule transition
                        est proposée — celle qu'autorise la base. ---- */}
                <div style={{ marginTop: 14, paddingTop: 14, borderTop: "1px solid #F0ECE8", display: "flex", alignItems: "center", gap: 10, flexWrap: "wrap" }}>
                  {/* ── À GAUCHE : les recours, groupés et en retrait ──────
                      Fond blanc, jamais d'aplat : on les trouve toujours à la
                      même place sans jamais les viser par erreur. */}
                  <Link href={detailHref} style={{ ...actionBtn, background: "#fff", border: "1px solid #E4DFDA", color: "#5C5560" }}>
                    Détail
                  </Link>

                  {o.statusRaw !== "paid" && o.statusRaw !== "cancelled" && (
                    <form action={cancelOrder} style={{ display: "flex" }}>
                      <input type="hidden" name="id" value={o.id} />
                      {/* Annuler est IRRÉVERSIBLE — la base refuse de revenir en
                          arrière — et le bouton voisine avec celui qui fait
                          avancer la commande. D'où la confirmation. */}
                      <SubmitButton
                        danger
                        pendingLabel="Annulation…"
                        confirmTitle={`Annuler la commande #${o.number || "—"} ?`}
                        confirmLabel="Oui, annuler"
                        abortLabel="Retour"
                        confirm={`Table ${o.table.replace(/^T/, "")} · ${price(o.total)}. La commande sera annulée pour le client comme pour le serveur, et cette action est IRRÉVERSIBLE.`}
                        style={{ ...actionBtn, background: "#fff", border: "1px solid #D6454544", color: colors.danger }}
                      >
                        Annuler
                      </SubmitButton>
                    </form>
                  )}

                  {/* ── À DROITE : L'ACTION DE L'ÉTAPE, seule et colorée ──── */}
                  {next && (
                    <form action={advanceOrder} style={{ display: "flex", marginLeft: "auto" }}>
                      <input type="hidden" name="id" value={o.id} />
                      <input type="hidden" name="next" value={next.to} />
                      {/* `SubmitButton` : anneau de chargement et second clic
                          refusé pendant l'aller-retour. En salle la connexion
                          est parfois lente — sans retour visuel, on appuie deux
                          fois et on saute une étape. */}
                      <SubmitButton
                        pendingLabel="Envoi…"
                        style={{ ...actionBtn, background: colors.brand, color: "#fff", border: "none", boxShadow: "0 8px 20px rgba(244,104,46,.32)" }}
                      >
                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round">
                          <path d="M5 12.5l4.5 4.5L19 7" />
                        </svg>
                        {next.label}
                      </SubmitButton>
                    </form>
                  )}

                  {/* Encaissement : commande SERVIE et non réglée.
                      Enregistre le paiement espèces puis clôt la table. */}
                  {canCash && (
                    <form action={settleCashOrder} style={{ display: "flex", marginLeft: next ? undefined : "auto" }}>
                      <input type="hidden" name="id" value={o.id} />
                      <SubmitButton
                        pendingLabel="Encaissement…"
                        style={{ ...actionBtn, background: "#1F9D5B", color: "#fff", border: "none", boxShadow: "0 8px 20px rgba(31,157,91,.3)" }}
                      >
                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                          <path d="M12 1v22M17 5H9.5a3.5 3.5 0 000 7h5a3.5 3.5 0 010 7H6" />
                        </svg>
                        Encaisser {price(o.total)}
                      </SubmitButton>
                    </form>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* « Afficher plus » : simple lien ?n=+50 — la page reste un composant
          serveur, et le lien se partage/rafraîchit sans perdre l'endroit. */}
      {hasMore && (
        <div style={{ display: "flex", justifyContent: "center", marginTop: 16 }}>
          <Link
            href={(() => {
              const q = new URLSearchParams();
              if (serverId) q.set("serveur", serverId);
              if (status) q.set("statut", status);
              if (date) q.set("date", date);
              else if (periode) q.set("periode", periode);
              q.set("n", String(shown + 50));
              return `/admin/commandes?${q.toString()}`;
            })()}
            style={{ height: 44, padding: "0 22px", display: "inline-flex", alignItems: "center", borderRadius: 12, background: "#fff", border: "1px solid #E4DFDA", color: "#1A1520", font: "600 13px var(--font)", textDecoration: "none", boxShadow: "0 4px 12px rgba(23,19,28,.05)" }}
          >
            Afficher plus de commandes
          </Link>
        </div>
      )}

      {/* Détail en panneau latéral, PAR-DESSUS le journal. `closeHref` reprend
          les filtres courants : on retrouve la liste exactement comme on l'a
          quittée. */}
      {detail && (
        <OrderPanel
          detail={detail}
          closeHref={href({})}
          workflow={workflow}
          tables={salle.map((t) => ({ id: t.id, label: t.label }))}
          autresCommandes={aRegrouper}
        />
      )}
    </div>
  );
}
