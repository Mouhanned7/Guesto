import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { getLiveOrders, type OrderStatus, type PaymentStatus } from "@/data/admin";
import { price } from "@/lib/format";

const STATUS: Record<OrderStatus, { bg: string; fg: string; dot: string }> = {
  "en attente": { bg: "#FDF0E3", fg: "#C7841E", dot: "#C7841E" },
  "confirmée": { bg: "#FCEAE2", fg: "#F4682E", dot: "#F4682E" },
  "en préparation": { bg: "#EAF1FE", fg: "#4285F4", dot: "#4285F4" },
  "servie": { bg: "#E7F6EC", fg: "#1F9D5B", dot: "#1F9D5B" },
  "payée": { bg: "#E7F6EC", fg: "#1F9D5B", dot: "#1F9D5B" },
  "annulée": { bg: "#FDECEC", fg: "#D64545", dot: "#D64545" },
};
const PAY: Record<PaymentStatus, { bg: string; fg: string }> = {
  "payée": { bg: "#E7F6EC", fg: "#1F9D5B" },
  "partielle": { bg: "#F5EEF9", fg: "#8A4FBE" },
  "non payée": { bg: "#FDF0E3", fg: "#C7841E" },
};
const COLS = "0.8fr 1.1fr 0.8fr 1.1fr 0.9fr 1fr";

export default async function OrdersPage() {
  const orders = await getLiveOrders();
  const active = orders.filter((o) => !["payée", "annulée"].includes(o.status)).length;

  const filters = [
    `Toutes · ${orders.length}`,
    "En attente",
    "Confirmée",
    "En préparation",
    "Servie",
    "Payée",
  ];

  return (
    <div>
      <RealtimeRefresher table="orders" />
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Commandes</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>Mise à jour en temps réel · {active} active{active > 1 ? "s" : ""}</div>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 8, padding: "8px 14px", borderRadius: 12, background: "#E7F6EC" }}>
          <span style={{ width: 8, height: 8, borderRadius: "50%", background: "#1F9D5B" }} />
          <span style={{ font: "600 12px var(--font)", color: "#1F9D5B" }}>En direct</span>
        </div>
      </div>

      {/* filters */}
      <div style={{ display: "flex", gap: 10, flexWrap: "wrap", alignItems: "center", marginTop: 22 }}>
        {filters.map((f, i) => (
          <span key={f} style={{ padding: "9px 15px", borderRadius: 12, background: i === 0 ? "#17131C" : "#fff", color: i === 0 ? "#fff" : "#5C5560", font: "600 12px var(--font)", boxShadow: i === 0 ? "none" : "0 4px 12px rgba(23,19,28,.05)" }}>
            {f}
          </span>
        ))}
        <div style={{ flex: 1 }} />
        {["Serveur", "Paiement"].map((f) => (
          <span key={f} style={{ display: "flex", alignItems: "center", gap: 7, padding: "9px 15px", borderRadius: 12, background: "#fff", color: "#5C5560", font: "600 12px var(--font)", boxShadow: "0 4px 12px rgba(23,19,28,.05)" }}>
            {f}
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M6 9l6 6 6-6" /></svg>
          </span>
        ))}
      </div>

      {/* table header */}
      <div style={{ display: "grid", gridTemplateColumns: COLS, gap: 12, padding: "18px 20px 10px", font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".04em" }}>
        <span>TABLE</span><span>SERVEUR</span><span>HEURE</span><span>STATUT</span><span>MONTANT</span><span>PAIEMENT</span>
      </div>

      <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
        {orders.length === 0 && (
          <div style={{ padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune commande pour le moment — elles apparaîtront ici en temps réel.
          </div>
        )}
        {orders.map((o) => {
          const st = STATUS[o.status];
          const pay = PAY[o.payment];
          return (
            <div
              key={o.id}
              style={{
                display: "grid",
                gridTemplateColumns: COLS,
                gap: 12,
                alignItems: "center",
                padding: "16px 20px",
                borderRadius: 15,
                background: "#fff",
                boxShadow: o.hot ? "0 8px 22px rgba(244,104,46,.16)" : "0 6px 16px rgba(23,19,28,.04)",
                border: o.hot ? "1.5px solid #F4682E" : "1.5px solid transparent",
              }}
            >
              <div style={{ display: "flex", alignItems: "center", gap: 9 }}>
                <span style={{ width: 9, height: 9, borderRadius: "50%", background: st.dot }} />
                <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>Table {o.table.replace(/^T/, "")}</span>
              </div>
              <div style={{ display: "flex", alignItems: "center", gap: 9 }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={o.serverAvatar} alt={o.server} style={{ width: 28, height: 28, borderRadius: 8, objectFit: "cover" }} />
                <span style={{ font: "500 13px var(--font)", color: "#5C5560" }}>{o.server}</span>
              </div>
              <span style={{ font: "500 13px var(--font)", color: "#5C5560" }}>{o.time}</span>
              <span style={{ justifySelf: "start", padding: "5px 12px", borderRadius: 11, background: st.bg, color: st.fg, font: "600 12px var(--font)", textTransform: "capitalize" }}>{o.status}</span>
              <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{price(o.total)}</span>
              <span style={{ justifySelf: "start", padding: "5px 12px", borderRadius: 11, background: pay.bg, color: pay.fg, font: "600 12px var(--font)", textTransform: "capitalize" }}>{o.payment}</span>
            </div>
          );
        })}
      </div>
    </div>
  );
}
