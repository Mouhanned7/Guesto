import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import AddTableForm from "@/components/admin/AddTableForm";
import QrCode from "@/components/admin/QrCode";
import OrderPanel, { ORDER_STATUS_COLORS, PAYMENT_COLORS } from "@/components/admin/OrderPanel";
import {
  getAdminTables,
  getLiveOrders,
  getOrderDetail,
  getOwner,
  type AdminOrder,
  type AdminTable,
} from "@/data/admin";
import { getOrderWorkflow, displayStatus, type OrderWorkflow } from "@/data/admin";
import ShareMenuModal from "@/components/admin/ShareMenuModal";
import SubmitButton from "@/components/ui/SubmitButton";
import { createRemoteTable, regenerateQr, removeTable, toggleTableReserved } from "@/lib/admin-actions";
import { REMOTE_TABLE_LABEL, tableQrUrl } from "@/lib/qr-config";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";

const shareBtn: React.CSSProperties = {
  display: "inline-flex",
  alignItems: "center",
  gap: 8,
  padding: "0 18px",
  height: 44,
  borderRadius: 13,
  border: "1px solid #E4DFDA",
  background: "#fff",
  color: "#1A1520",
  font: "600 13px var(--font)",
};

const ShareIcon = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#1A1520" strokeWidth="1.9">
    <circle cx="18" cy="5" r="3" />
    <circle cx="6" cy="12" r="3" />
    <circle cx="18" cy="19" r="3" />
    <path d="M8.6 10.7l6.8-3.4M8.6 13.3l6.8 3.4" />
  </svg>
);

const QrIcon = ({ fill = "#1A1520" }: { fill?: string }) => (
  <svg width="22" height="22" viewBox="0 0 24 24" fill={fill}>
    <path d="M3 3h6v6H3zM5 5v2h2V5zM15 3h6v6h-6zM17 5v2h2V5zM3 15h6v6H3zM5 17v2h2v-2zM13 13h3v3h-3zM18 13h3v3h-3zM13 18h3v3h-3zM18 18h3v3h-3z" />
  </svg>
);

/**
 * Plan de salle + historique : cliquer une table ouvre l'historique complet de
 * ses commandes (?table=), puis le détail d'une commande (?commande=) avec les
 * actions du cycle de vie — l'écran remplace l'ancienne section /commandes.
 */
export default async function TablesPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const qrTableId = typeof params.qr === "string" ? params.qr : "";
  const historyTableId = typeof params.table === "string" ? params.table : "";
  const detailId = typeof params.commande === "string" ? params.commande : "";

  const [tables, detail, owner, workflow] = await Promise.all([
    getAdminTables(),
    detailId ? getOrderDetail(detailId) : Promise.resolve(null),
    getOwner(), // mémoïsé par requête — le layout l'a déjà chargé
    // Parcours de commande : le panneau de détail ne doit proposer que les
    // étapes que ce restaurant tient réellement.
    getOrderWorkflow(),
  ]);
  const historyTable = tables.find((t) => t.id === historyTableId) ?? null;
  const history = historyTable ? await getLiveOrders(100, { tableId: historyTable.id }) : [];

  // Table virtuelle « En ligne » : son lien se partage (menu sans table), elle
  // n'apparaît pas sur le plan de salle.
  const remoteTable = tables.find((t) => t.label === REMOTE_TABLE_LABEL) ?? null;
  const floorTables = tables.filter((t) => t.label !== REMOTE_TABLE_LABEL);
  const shareOpen = params.partage === "1" && !!remoteTable;

  const occupied = floorTables.filter((t) => t.status === "occupied" || t.status === "awaiting").length;
  const qrTable = tables.find((t) => t.id === qrTableId) ?? null;
  const backHref = historyTable ? `/admin/tables?table=${historyTable.id}` : "/admin/tables";

  return (
    <div>
      {/* Tout le cycle de commande en DIRECT : nouvelle commande, articles
          ajoutés par le serveur, statuts, encaissements, plan de salle. */}
      <RealtimeRefresher tables={["orders", "order_items", "tables", "payments"]} />
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Tables</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {floorTables.length} tables · {occupied} occupée{occupied > 1 ? "s" : ""} · cliquez une table pour son historique
          </div>
        </div>
        <div style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
          {/* Lien du menu sans table (table virtuelle « En ligne ») : créée au
              premier clic, puis on ouvre directement la fenêtre de partage. */}
          {remoteTable ? (
            <Link href="/admin/tables?partage=1" style={shareBtn}>
              <ShareIcon /> Partager le menu
            </Link>
          ) : (
            <form action={createRemoteTable}>
              <button type="submit" style={{ ...shareBtn, cursor: "pointer" }}>
                <ShareIcon /> Partager le menu
              </button>
            </form>
          )}
          {/* Toutes les étiquettes d'un coup : ouvrir quarante fiches pour
              télécharger quarante JPEG n'est pas une ouverture de restaurant. */}
          {floorTables.length > 0 && (
            <a href="/admin/imprimer-qr" target="_blank" title="Tous les QR de vos tables sur une planche à imprimer (ou à enregistrer en PDF)" style={shareBtn}>
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                <path d="M6 9V3h12v6" />
                <rect x="4" y="9" width="16" height="8" rx="2" />
                <path d="M7 17h10v4H7z" />
              </svg>
              Tous les QR (PDF)
            </a>
          )}
          <AddTableForm variant="button" />
        </div>
      </div>

      {/* legend */}
      <div style={{ display: "flex", gap: 20, margin: "20px 0" }}>
        <Legend color={colors.success} label="Libre" />
        <Legend color={colors.violet} label="Réservée" />
        <Legend color={colors.brand} label="Occupée" />
        <Legend color={colors.amber} label="Prête · à encaisser" />
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "repeat(4,1fr)", gap: 18 }}>
        {floorTables.map((t) => (
          <TableCard key={t.id} table={t} />
        ))}
        <AddTableForm variant="tile" />
      </div>

      {shareOpen && remoteTable && (
        <ShareMenuModal
          url={tableQrUrl(remoteTable.qrToken)}
          restaurantName={owner.restaurantName}
          restaurantLogo={owner.restaurantLogo}
          restaurantColor={owner.restaurantColor}
        />
      )}
      {qrTable && (
        <QrModal
          table={qrTable}
          restaurantName={owner.restaurantName}
          restaurantLogo={owner.restaurantLogo}
          restaurantColor={owner.restaurantColor}
        />
      )}
      {historyTable && !detail && (
        <HistoryPanel table={historyTable} orders={history} workflow={workflow} />
      )}
      {detail && (
        <OrderPanel
          detail={detail}
          closeHref={backHref}
          workflow={workflow}
          tables={tables.map((t) => ({ id: t.id, label: t.label }))}
        />
      )}
    </div>
  );
}

/** Carte d'une table : état (libre / réservée / occupée / à encaisser) +
 *  étape de la commande en cours + actions (QR, réservation, suppression). */
function TableCard({ table: t }: { table: AdminTable }) {
  const smallBtn: React.CSSProperties = {
    width: 30,
    height: 30,
    borderRadius: 9,
    border: "none",
    cursor: "pointer",
    display: "flex",
    alignItems: "center",
    justifyContent: "center",
  };

  if (t.status === "free" || t.status === "reserved") {
    const isReserved = t.status === "reserved";
    const accent = isReserved ? colors.violet : colors.success;
    return (
      <div style={{ background: "#fff", borderRadius: 18, padding: 20, height: 170, position: "relative", boxShadow: "0 8px 22px rgba(23,19,28,.05)", border: `1.5px solid ${isReserved ? "#F5EEF9" : "#E7F6EC"}` }}>
        <Link href={`/admin/tables?table=${t.id}`} title="Voir l'historique des commandes" style={{ display: "block" }}>
          <div style={{ font: "800 26px var(--font)", color: "#1A1520" }}>{t.label}</div>
          <div style={{ font: "500 12px var(--font)", color: accent, marginTop: 2 }}>
            {isReserved ? "Réservée" : "Libre"}
          </div>
        </Link>
        <Link href={`/admin/tables?qr=${t.id}`} title="Afficher le QR code" style={{ position: "absolute", top: 16, right: 16, width: 46, height: 46, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
          <QrIcon />
        </Link>
        <div style={{ position: "absolute", bottom: 16, left: 20, right: 14, display: "flex", alignItems: "center", justifyContent: "space-between", gap: 8 }}>
          {/* réserver / libérer */}
          <form action={toggleTableReserved}>
            <input type="hidden" name="id" value={t.id} />
            <input type="hidden" name="reserved" value={isReserved ? "false" : "true"} />
            <SubmitButton
              style={{ padding: "0 12px", height: 30, borderRadius: 9, border: "none", background: isReserved ? "#F5EEF9" : "#F5F3F1", color: isReserved ? colors.violet : "#5C5560", font: "600 12px var(--font)" }}
            >
              {isReserved ? "Libérer" : "Réserver"}
            </SubmitButton>
          </form>
          <form action={removeTable}>
            <input type="hidden" name="id" value={t.id} />
            <SubmitButton
              title="Supprimer la table"
              aria-label={`Supprimer ${t.label}`}
              style={{ ...smallBtn, background: "#FDECEC", color: colors.danger }}
              danger
              confirmTitle={`Supprimer la table ${t.label} ?`}
              confirm={`Son QR code imprimé cessera de fonctionner. Si des commandes y sont rattachées, la table est désactivée plutôt que supprimée — son historique reste consultable.`}
            >
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke={colors.danger} strokeWidth="2"><path d="M3 6h18M8 6V4a1 1 0 011-1h6a1 1 0 011 1v2M6 6l1 15a1 1 0 001 1h8a1 1 0 001-1l1-15" /></svg>
            </SubmitButton>
          </form>
        </div>
      </div>
    );
  }

  const bg = t.status === "occupied" ? colors.brand : colors.amber;
  const shadow = t.status === "occupied" ? "0 10px 24px rgba(244,104,46,.28)" : "0 10px 24px rgba(199,132,30,.24)";
  return (
    <div style={{ position: "relative" }}>
      <Link href={`/admin/tables?table=${t.id}`} title="Voir l'historique des commandes" style={{ display: "block", background: bg, borderRadius: 18, padding: 20, height: 170, position: "relative", boxShadow: shadow }}>
        <div style={{ font: "800 26px var(--font)", color: "#fff" }}>{t.label}</div>
        <div style={{ font: "500 12px var(--font)", color: "rgba(255,255,255,.88)", marginTop: 2 }}>{t.who}</div>
        {t.orderStep && (
          <span style={{ display: "inline-block", marginTop: 10, padding: "4px 10px", borderRadius: 9, background: "rgba(255,255,255,.24)", color: "#fff", font: "600 11px var(--font)" }}>
            {t.orderStep}
          </span>
        )}
        <div style={{ position: "absolute", bottom: 18, left: 20, font: "600 12px var(--font)", color: "#fff" }}>{t.info}</div>
      </Link>
      {/* QR accessible aussi table OCCUPÉE : un client qui rejoint la table en
          cours de repas doit pouvoir scanner (réimpression, tablette…). */}
      <Link href={`/admin/tables?qr=${t.id}`} title="Afficher le QR code" style={{ position: "absolute", top: 16, right: 16, width: 46, height: 46, borderRadius: 10, background: "rgba(255,255,255,.22)", display: "flex", alignItems: "center", justifyContent: "center" }}>
        <QrIcon fill="#fff" />
      </Link>
    </div>
  );
}

/** Panneau latéral : historique complet des commandes d'une table. */
function HistoryPanel({
  table,
  orders,
  workflow,
}: {
  table: AdminTable;
  orders: AdminOrder[];
  /** Parcours du restaurant : le libellé d'un statut en dépend. */
  workflow: OrderWorkflow;
}) {
  const active = orders.filter((o) => !["payée", "annulée"].includes(o.status));
  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 60, display: "flex", justifyContent: "flex-end" }}>
      <Link href="/admin/tables" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <aside className="noscroll" style={{ position: "relative", width: 430, maxWidth: "94vw", height: "100%", background: "#fff", boxShadow: "-24px 0 60px rgba(23,19,28,.18)", padding: "26px 26px 30px", overflowY: "auto", fontFamily: "var(--font)" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div>
            <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>Table {table.label.replace(/^T/, "")}</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
              {orders.length} commande{orders.length > 1 ? "s" : ""} · {active.length} en cours
            </div>
          </div>
          <Link href="/admin/tables" aria-label="Fermer" style={{ width: 34, height: 34, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "22px 0 10px" }}>HISTORIQUE DES COMMANDES</div>

        {orders.length === 0 && (
          <div style={{ padding: "26px 16px", borderRadius: 14, background: "#F9F7F5", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune commande sur cette table pour le moment.
          </div>
        )}

        <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
          {orders.map((o) => {
            const statut = displayStatus(o.status, workflow);
            const st = ORDER_STATUS_COLORS[statut];
            const pay = PAYMENT_COLORS[o.payment];
            return (
              <Link
                key={o.id}
                href={`/admin/tables?table=${table.id}&commande=${o.id}`}
                style={{ display: "block", padding: "13px 15px", borderRadius: 14, background: "#F9F7F5", border: o.hot ? "1.5px solid #F4682E" : "1.5px solid transparent" }}
              >
                <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
                  <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>#{o.number || "—"}</span>
                  <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{price(o.total)}</span>
                </div>
                <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginTop: 6 }}>
                  <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>{o.date} · {o.time} · {o.customer}</span>
                  <span style={{ display: "flex", gap: 6 }}>
                    <span style={{ padding: "3px 9px", borderRadius: 9, background: st.bg, color: st.fg, font: "600 11px var(--font)", textTransform: "capitalize" }}>{statut}</span>
                    <span style={{ padding: "3px 9px", borderRadius: 9, background: pay.bg, color: pay.fg, font: "600 11px var(--font)", textTransform: "capitalize" }}>{o.payment}</span>
                  </span>
                </div>
              </Link>
            );
          })}
        </div>
      </aside>
    </div>
  );
}

/** Modal QR : aperçu scannable + régénération du jeton (invalide l'ancien QR imprimé). */
function QrModal({
  table,
  restaurantName,
  restaurantLogo,
  restaurantColor,
}: {
  table: AdminTable;
  restaurantName: string;
  restaurantLogo: string;
  restaurantColor: string;
}) {
  // Adresse encodée : le SITE PUBLIC (src/lib/qr-config.ts) — scannable depuis
  // n'importe quel réseau. Le restaurant et la table sont résolus par /t/<jeton>.
  const url = tableQrUrl(table.qrToken);
  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 70, display: "flex", alignItems: "center", justifyContent: "center" }}>
      <Link href="/admin/tables" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <div style={{ position: "relative", width: 620, maxWidth: "92vw", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, textAlign: "center", fontFamily: "var(--font)" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>QR — Table {table.label.replace(/^T/, "")}</div>
          <Link href="/admin/tables" aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        <div style={{ display: "block", padding: 18, borderRadius: 18, border: "1.5px solid #ECE8E4", marginTop: 20 }}>
          {/* Étiquette (nom du restaurant + table) visible à l'écran ET dans
              le fichier téléchargé pour impression. */}
          <QrCode
            value={url}
            downloadName={`qr-${table.label.toLowerCase()}`}
            title={restaurantName}
            subtitle={`Table ${table.label.replace(/^T/, "")}`}
            restaurantLogo={restaurantLogo}
            restaurantColor={restaurantColor}
          />
        </div>
        <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 14, wordBreak: "break-all" }}>{url}</div>

        <form action={regenerateQr} style={{ marginTop: 16 }}>
          <input type="hidden" name="id" value={table.id} />
          <SubmitButton
            title="L'ancien QR imprimé sera invalidé"
            pendingLabel="Régénération…"
            confirmTitle={`Régénérer le QR de la table ${table.label} ?`}
            confirm="L'autocollant déjà imprimé cessera IMMÉDIATEMENT de fonctionner : il faudra le remplacer par le nouveau. À ne faire que si l'ancien a été copié ou détourné."
            confirmLabel="Régénérer"
            style={{ width: "100%", height: 46, borderRadius: 13, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 13px var(--font)" }}
          >
            Régénérer le QR (invalide l&apos;ancien)
          </SubmitButton>
        </form>
      </div>
    </div>
  );
}

function Legend({ color, label }: { color: string; label: string }) {
  return (
    <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
      <span style={{ width: 11, height: 11, borderRadius: 3, background: color }} />
      <span style={{ font: "500 12px var(--font)", color: "#5C5560" }}>{label}</span>
    </div>
  );
}
