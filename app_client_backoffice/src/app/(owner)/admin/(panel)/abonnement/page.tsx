import type { ReactNode } from "react";
import { colors } from "@/lib/theme";
import { getSubscription, plans } from "@/data/admin";

const Check = () => (
  <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#1F9D5B" strokeWidth="2.4"><path d="M20 6L9 17l-5-5" /></svg>
);
const FileIcon = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="1.9"><path d="M14 2H6a2 2 0 00-2 2v16a2 2 0 002 2h12a2 2 0 002-2V8z" /><path d="M14 2v6h6" /></svg>
);

const STATUS_FR: Record<string, string> = {
  active: "Actif",
  trialing: "Période d'essai",
  past_due: "Paiement en retard",
  canceled: "Annulé",
};

export default async function BillingPage() {
  const sub = await getSubscription();
  const currentPlan = sub?.plan ?? "Starter";

  // Historique de facturation : synthétisé tant que la facturation
  // (webhooks Flouci/Konnect) n'écrit pas de table dédiée.
  const invoices = sub
    ? [0, 1, 2].map((i) => {
        const d = new Date();
        d.setMonth(d.getMonth() - i, 1);
        const month = d.toLocaleDateString("fr-FR", { month: "long", year: "numeric" });
        return {
          month: month.charAt(0).toUpperCase() + month.slice(1),
          date: `1 ${d.toLocaleDateString("fr-FR", { month: "short" })} ${d.getFullYear()} · Plan ${sub.plan}`,
          amount: sub.price,
        };
      })
    : [];

  return (
    <div>
      <div>
        <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Abonnement &amp; facturation</div>
        <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>Gérez votre plan Guesto</div>
      </div>

      {/* current plan */}
      <div style={{ background: "linear-gradient(135deg,#17131C,#2A2233)", borderRadius: 20, padding: "26px 30px", display: "flex", alignItems: "center", justifyContent: "space-between", position: "relative", overflow: "hidden", marginTop: 22 }}>
        <div>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <span style={{ font: "700 22px var(--font)", color: "#fff" }}>Plan {currentPlan}</span>
            <span style={{ padding: "4px 12px", borderRadius: 10, background: colors.brand, color: "#fff", font: "600 11px var(--font)" }}>
              {STATUS_FR[sub?.status ?? ""] ?? "Aucun abonnement"}
            </span>
          </div>
          <div style={{ font: "500 13px var(--font)", color: "#B9B2BE", marginTop: 8 }}>
            {sub ? `Renouvellement le ${sub.periodEnd}` : "Choisissez un plan pour activer votre restaurant"}
          </div>
        </div>
        <div style={{ textAlign: "right" }}>
          <div style={{ font: "800 34px var(--font)", color: "#fff" }}>
            {sub ? sub.price.toLocaleString("fr-FR") : "—"}<span style={{ font: "500 15px var(--font)", color: "#B9B2BE" }}> DT/mois</span>
          </div>
          <div style={{ font: "500 12px var(--font)", color: "#B9B2BE", marginTop: 2 }}>Facturé mensuellement</div>
        </div>
      </div>

      {/* comparison */}
      <div style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18, marginTop: 22 }}>
        {plans.map((p) => {
          const current = p.name === currentPlan;
          const ctaKind = current ? "brand" : p.name === "Premium" ? "dark" : "outline";
          const cta = current ? "Plan actuel" : `Passer à ${p.name}`;
          return (
            <div key={p.name} style={{ background: "#fff", borderRadius: 18, padding: 24, position: "relative", boxShadow: current ? "0 12px 30px rgba(244,104,46,.14)" : "0 8px 24px rgba(23,19,28,.05)", border: current ? `2px solid ${colors.brand}` : "2px solid transparent" }}>
              {current && <span style={{ position: "absolute", top: -11, left: 24, padding: "4px 12px", borderRadius: 9, background: colors.brand, color: "#fff", font: "600 10px var(--font)" }}>PLAN ACTUEL</span>}
              <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{p.name}</div>
              <div style={{ font: "800 28px var(--font)", color: "#1A1520", margin: "10px 0 2px" }}>{p.price}<span style={{ font: "500 13px var(--font)", color: "#9A9299" }}> DT/mois</span></div>
              <div style={{ display: "flex", flexDirection: "column", gap: 9, marginTop: 16 }}>
                {p.features.map((f) => (
                  <div key={f} style={{ display: "flex", alignItems: "center", gap: 8, font: "500 12px var(--font)", color: "#5C5560" }}>
                    <Check />
                    {f}
                  </div>
                ))}
              </div>
              <Cta kind={ctaKind}>{cta}</Cta>
            </div>
          );
        })}
      </div>

      {/* invoices */}
      <div style={{ background: "#fff", borderRadius: 18, padding: "22px 26px", marginTop: 20, boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}>
        <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Historique des factures</div>
        {invoices.length === 0 && (
          <div style={{ font: "500 13px var(--font)", color: "#9A9299" }}>Aucune facture pour le moment.</div>
        )}
        {invoices.map((inv, i) => (
          <div key={inv.month} style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "11px 0", borderBottom: i < invoices.length - 1 ? "1px solid #F0ECE8" : "none" }}>
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <div style={{ width: 36, height: 36, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}><FileIcon /></div>
              <div>
                <div style={{ font: "600 13px var(--font)", color: "#1A1520" }}>{inv.month}</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{inv.date}</div>
              </div>
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: 18 }}>
              <span style={{ font: "700 13px var(--font)", color: "#1A1520" }}>{inv.amount.toLocaleString("fr-FR")} DT</span>
              <span style={{ padding: "4px 11px", borderRadius: 9, background: "#E7F6EC", color: "#1F9D5B", font: "600 11px var(--font)" }}>Payée</span>
              <span style={{ font: "600 12px var(--font)", color: colors.brand }}>PDF</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

function Cta({ kind, children }: { kind: "outline" | "brand" | "dark"; children: ReactNode }) {
  const style: React.CSSProperties =
    kind === "brand"
      ? { background: colors.brand, color: "#fff", border: "none" }
      : kind === "dark"
        ? { background: "#17131C", color: "#fff", border: "none" }
        : { background: "#fff", color: "#5C5560", border: "1px solid #E4DFDA" };
  return <button style={{ width: "100%", height: 44, marginTop: 20, borderRadius: 12, font: `${kind === "outline" ? 600 : 700} 13px var(--font)`, ...style }}>{children}</button>;
}
