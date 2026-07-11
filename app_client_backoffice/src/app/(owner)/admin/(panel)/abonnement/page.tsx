import type { ReactNode } from "react";
import { colors } from "@/lib/theme";

const Check = () => (
  <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#1F9D5B" strokeWidth="2.4"><path d="M20 6L9 17l-5-5" /></svg>
);
const Cross = () => (
  <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#D8D1CB" strokeWidth="2.4"><path d="M6 6l12 12M18 6L6 18" /></svg>
);
const FileIcon = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="1.9"><path d="M14 2H6a2 2 0 00-2 2v16a2 2 0 002 2h12a2 2 0 002-2V8z" /><path d="M14 2v6h6" /></svg>
);

type Plan = { name: string; price: number; features: { label: string; on: boolean }[]; cta: string; ctaKind: "outline" | "brand" | "dark"; current?: boolean };
const PLANS: Plan[] = [
  { name: "Starter", price: 19, cta: "Rétrograder", ctaKind: "outline", features: [{ label: "Jusqu'à 5 tables", on: true }, { label: "Menu & QR", on: true }, { label: "Statistiques", on: false }] },
  { name: "Pro", price: 49, cta: "Plan actuel", ctaKind: "brand", current: true, features: [{ label: "Tables illimitées", on: true }, { label: "Statistiques avancées", on: true }, { label: "Programme de points", on: true }] },
  { name: "Premium", price: 99, cta: "Passer à Premium", ctaKind: "dark", features: [{ label: "Tout du plan Pro", on: true }, { label: "Multi-restaurants", on: true }, { label: "Support prioritaire", on: true }] },
];
const INVOICES = [
  { month: "Juillet 2026", date: "1 juil. 2026 · Plan Pro" },
  { month: "Juin 2026", date: "1 juin 2026 · Plan Pro" },
  { month: "Mai 2026", date: "1 mai 2026 · Plan Pro" },
];

export default function BillingPage() {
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
            <span style={{ font: "700 22px var(--font)", color: "#fff" }}>Plan Pro</span>
            <span style={{ padding: "4px 12px", borderRadius: 10, background: colors.brand, color: "#fff", font: "600 11px var(--font)" }}>Actif</span>
          </div>
          <div style={{ font: "500 13px var(--font)", color: "#B9B2BE", marginTop: 8 }}>Renouvellement le 1er août 2026 · Visa ····4921</div>
        </div>
        <div style={{ textAlign: "right" }}>
          <div style={{ font: "800 34px var(--font)", color: "#fff" }}>$49<span style={{ font: "500 15px var(--font)", color: "#B9B2BE" }}>/mois</span></div>
          <div style={{ font: "500 12px var(--font)", color: "#B9B2BE", marginTop: 2 }}>Facturé mensuellement</div>
        </div>
      </div>

      {/* comparison */}
      <div style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18, marginTop: 22 }}>
        {PLANS.map((p) => (
          <div key={p.name} style={{ background: "#fff", borderRadius: 18, padding: 24, position: "relative", boxShadow: p.current ? "0 12px 30px rgba(244,104,46,.14)" : "0 8px 24px rgba(23,19,28,.05)", border: p.current ? `2px solid ${colors.brand}` : "2px solid transparent" }}>
            {p.current && <span style={{ position: "absolute", top: -11, left: 24, padding: "4px 12px", borderRadius: 9, background: colors.brand, color: "#fff", font: "600 10px var(--font)" }}>PLAN ACTUEL</span>}
            <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{p.name}</div>
            <div style={{ font: "800 28px var(--font)", color: "#1A1520", margin: "10px 0 2px" }}>${p.price}<span style={{ font: "500 13px var(--font)", color: "#9A9299" }}>/mois</span></div>
            <div style={{ display: "flex", flexDirection: "column", gap: 9, marginTop: 16 }}>
              {p.features.map((f) => (
                <div key={f.label} style={{ display: "flex", alignItems: "center", gap: 8, font: "500 12px var(--font)", color: f.on ? "#5C5560" : "#9A9299" }}>
                  {f.on ? <Check /> : <Cross />}
                  {f.label}
                </div>
              ))}
            </div>
            <Cta kind={p.ctaKind}>{p.cta}</Cta>
          </div>
        ))}
      </div>

      {/* invoices */}
      <div style={{ background: "#fff", borderRadius: 18, padding: "22px 26px", marginTop: 20, boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}>
        <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Historique des factures</div>
        {INVOICES.map((inv, i) => (
          <div key={inv.month} style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "11px 0", borderBottom: i < INVOICES.length - 1 ? "1px solid #F0ECE8" : "none" }}>
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <div style={{ width: 36, height: 36, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}><FileIcon /></div>
              <div>
                <div style={{ font: "600 13px var(--font)", color: "#1A1520" }}>{inv.month}</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{inv.date}</div>
              </div>
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: 18 }}>
              <span style={{ font: "700 13px var(--font)", color: "#1A1520" }}>$49.00</span>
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
