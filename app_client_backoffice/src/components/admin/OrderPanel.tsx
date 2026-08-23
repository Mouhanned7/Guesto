import Link from "next/link";
import type { AdminOrderDetail, OrderStatus, PaymentStatus } from "@/data/admin";
import { advanceOrder, cancelOrder, settleCashOrder } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import SubmitButton from "@/components/ui/SubmitButton";

/** Couleurs des chips de statut de commande — partagées tables/dashboard. */
export const ORDER_STATUS_COLORS: Record<OrderStatus, { bg: string; fg: string; dot: string }> = {
  "en attente": { bg: "#FDF0E3", fg: "#C7841E", dot: "#C7841E" },
  "confirmée": { bg: "#FCEAE2", fg: "#F4682E", dot: "#F4682E" },
  "en préparation": { bg: "#EAF1FE", fg: "#4285F4", dot: "#4285F4" },
  "prête": { bg: "#E7F6EC", fg: "#1F9D5B", dot: "#1F9D5B" },
  "payée": { bg: "#E7F6EC", fg: "#1F9D5B", dot: "#1F9D5B" },
  "annulée": { bg: "#FDECEC", fg: "#D64545", dot: "#D64545" },
};
export const PAYMENT_COLORS: Record<PaymentStatus, { bg: string; fg: string }> = {
  "payée": { bg: "#E7F6EC", fg: "#1F9D5B" },
  "partielle": { bg: "#F5EEF9", fg: "#8A4FBE" },
  "non payée": { bg: "#FDF0E3", fg: "#C7841E" },
};

/** Panneau latéral : détail + actions du cycle de vie. Les actions passent par
 *  la RLS et le trigger enforce_order_transition — aucune étape ne peut être
 *  sautée, et rien ne part en cuisine avant la confirmation du serveur. */
export default function OrderPanel({ detail, closeHref }: { detail: AdminOrderDetail; closeHref: string }) {
  const st = ORDER_STATUS_COLORS[detail.status];
  const actionBtn: React.CSSProperties = {
    width: "100%",
    height: 48,
    borderRadius: 13,
    border: "none",
    font: "700 14px var(--font)",
    cursor: "pointer",
  };

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 60, display: "flex", justifyContent: "flex-end" }}>
      <Link href={closeHref} aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <aside className="noscroll" style={{ position: "relative", width: 430, maxWidth: "94vw", height: "100%", background: "#fff", boxShadow: "-24px 0 60px rgba(23,19,28,.18)", padding: "26px 26px 30px", overflowY: "auto", fontFamily: "var(--font)" }}>
        {/* entête */}
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div>
            <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>Commande #{detail.number}</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
              Table {detail.table.replace(/^T/, "")} · {detail.time}
            </div>
          </div>
          <Link href={closeHref} aria-label="Fermer" style={{ width: 34, height: 34, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        {/* statut + paiement + serveur */}
        <div style={{ display: "flex", alignItems: "center", gap: 8, marginTop: 16 }}>
          <span style={{ padding: "6px 13px", borderRadius: 11, background: st.bg, color: st.fg, font: "600 12px var(--font)", textTransform: "capitalize" }}>{detail.status}</span>
          <span style={{ padding: "6px 13px", borderRadius: 11, background: PAYMENT_COLORS[detail.payment].bg, color: PAYMENT_COLORS[detail.payment].fg, font: "600 12px var(--font)", textTransform: "capitalize" }}>{detail.payment}</span>
          {detail.server && (
            <span style={{ marginLeft: "auto", display: "flex", alignItems: "center", gap: 7 }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img loading="lazy" decoding="async" src={detail.server.avatar} alt={detail.server.name} style={{ width: 26, height: 26, borderRadius: 8, objectFit: "cover" }} />
              <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>{detail.server.name.split(" ")[0]}</span>
            </span>
          )}
        </div>

        {/* Commentaire transmis par le client avec sa commande. */}
        {detail.note && (
          <div style={{ marginTop: 16, padding: "11px 14px", borderRadius: 13, background: "#FFF6EC" }}>
            <div style={{ font: "700 10.5px var(--font)", color: "#C7841E", letterSpacing: ".05em", marginBottom: 3 }}>COMMENTAIRE DU CLIENT</div>
            <div style={{ font: "500 13px/1.5 var(--font)", color: "#1A1520" }}>{detail.note}</div>
          </div>
        )}

        {/* articles */}
        <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "22px 0 10px" }}>ARTICLES</div>
        <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
          {detail.items.map((it) => (
            <div key={it.id} style={{ display: "flex", alignItems: "center", gap: 12, padding: 10, borderRadius: 13, background: "#F9F7F5" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img loading="lazy" decoding="async" src={it.image} alt={it.name} style={{ width: 44, height: 44, borderRadius: 10, objectFit: "cover" }} />
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ font: "600 13px var(--font)", color: "#1A1520", textDecoration: it.itemStatus === "rejected" ? "line-through" : "none" }}>{it.qty} × {it.name}</div>
                {it.note && (
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>« {it.note} »</div>
                )}
                {/* Ajout client après confirmation : le SERVEUR tranche depuis
                    son app — ici on ne fait qu'informer l'owner. */}
                {it.itemStatus === "pending" && (
                  <span style={{ display: "inline-block", marginTop: 3, padding: "2px 8px", borderRadius: 8, background: "#FDF0E3", color: "#C7841E", font: "600 10.5px var(--font)" }}>
                    Ajout à valider par le serveur
                  </span>
                )}
                {it.itemStatus === "rejected" && (
                  <span style={{ display: "inline-block", marginTop: 3, padding: "2px 8px", borderRadius: 8, background: "#F0EDEA", color: "#8b8490", font: "600 10.5px var(--font)" }}>
                    Refusé
                  </span>
                )}
              </div>
              <span style={{ font: "700 13px var(--font)", color: "#1A1520" }}>{price(it.total)}</span>
            </div>
          ))}
        </div>

        <div style={{ display: "flex", justifyContent: "space-between", padding: "16px 4px 0", font: "700 16px var(--font)", color: "#1A1520" }}>
          <span>Total</span>
          <span>{price(detail.total)}</span>
        </div>

        {/* paiements */}
        {detail.payments.length > 0 && (
          <>
            <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "20px 0 8px" }}>PAIEMENTS</div>
            {detail.payments.map((p, i) => (
              <div key={i} style={{ display: "flex", justifyContent: "space-between", font: "500 12px var(--font)", color: "#5C5560", padding: "5px 4px" }}>
                <span style={{ textTransform: "capitalize" }}>{p.provider.replace(/_/g, " ")} · {p.at}</span>
                <span style={{ font: "600 12px var(--font)", color: p.state === "succeeded" ? colors.success : colors.amber }}>{price(p.amount)}</span>
              </div>
            ))}
          </>
        )}

        {/* chronologie */}
        <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "20px 0 8px" }}>CHRONOLOGIE</div>
        <div style={{ display: "flex", flexDirection: "column", gap: 7 }}>
          {detail.timeline.map((t) => (
            <div key={t.label} style={{ display: "flex", alignItems: "center", gap: 10 }}>
              <span style={{ width: 9, height: 9, borderRadius: "50%", background: t.at ? colors.success : "#E4DFDA" }} />
              <span style={{ font: "500 12px var(--font)", color: t.at ? "#1A1520" : "#B0A8AE", flex: 1 }}>{t.label}</span>
              <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>
                {t.at ? new Date(t.at).toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" }) : "—"}
              </span>
            </div>
          ))}
        </div>

        {/* actions */}
        <div style={{ display: "flex", flexDirection: "column", gap: 10, marginTop: 26 }}>
          {detail.statusRaw === "pending_confirmation" && (
            <div style={{ padding: "12px 14px", borderRadius: 12, background: "#FDF0E3", font: "500 12px/1.5 var(--font)", color: "#C7841E" }}>
              En attente de confirmation par le serveur en salle — la commande ne part en cuisine qu&apos;après sa validation manuelle.
            </div>
          )}
          {detail.statusRaw === "confirmed" && (
            <form action={advanceOrder}>
              <input type="hidden" name="id" value={detail.id} />
              <input type="hidden" name="next" value="preparing" />
              <SubmitButton pendingLabel="…" style={{ ...actionBtn, background: colors.info, color: "#fff" }}>Lancer en préparation</SubmitButton>
            </form>
          )}
          {detail.statusRaw === "preparing" && (
            <form action={advanceOrder}>
              <input type="hidden" name="id" value={detail.id} />
              <input type="hidden" name="next" value="served" />
              <SubmitButton pendingLabel="…" style={{ ...actionBtn, background: colors.success, color: "#fff" }}>Marquer prête</SubmitButton>
            </form>
          )}
          {detail.statusRaw === "served" && (
            <form action={settleCashOrder}>
              <input type="hidden" name="id" value={detail.id} />
              <SubmitButton
                pendingLabel="Encaissement…"
                confirmTitle="Confirmer l'encaissement ?"
                confirm="La commande sera marquée PAYÉE et la table libérée. À valider seulement une fois l'argent reçu."
                confirmLabel="Encaisser"
                style={{ ...actionBtn, background: colors.brand, color: "#fff", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
              >
                Encaisser en espèces
              </SubmitButton>
            </form>
          )}
          {["pending_confirmation", "confirmed", "preparing"].includes(detail.statusRaw) && (
            <form action={cancelOrder}>
              <input type="hidden" name="id" value={detail.id} />
              <SubmitButton
                danger
                pendingLabel="Annulation…"
                confirmTitle="Annuler cette commande ?"
                confirm="Le client et le serveur en sont informés. Si la cuisine a déjà commencé, prévenez-la également."
                confirmLabel="Oui, annuler"
                abortLabel="Retour"
                style={{ ...actionBtn, background: "#fff", color: colors.danger, border: `1px solid ${colors.danger}44` }}
              >
                Annuler la commande
              </SubmitButton>
            </form>
          )}
        </div>
      </aside>
    </div>
  );
}
