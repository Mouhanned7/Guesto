import { colors } from "@/lib/theme";

type T = { label: string; status: "free" | "occupied" | "awaiting"; who?: string; info?: string };

const TABLES: T[] = [
  { label: "T1", status: "occupied", who: "Ali · 4 pers.", info: "$28.00 · #2204" },
  { label: "T2", status: "occupied", who: "Sara · 2 pers.", info: "$21.00 · #2207" },
  { label: "T3", status: "free" },
  { label: "T4", status: "awaiting", who: "Omar · 6 pers.", info: "$34.50 · à encaisser" },
  { label: "T5", status: "free" },
  { label: "T6", status: "occupied", who: "Groupe · 5 pers.", info: "$62.00 · #2206" },
  { label: "T7", status: "free" },
  { label: "T8", status: "occupied", who: "Rami · 3 pers.", info: "$19.50 · #2209" },
  { label: "T9", status: "awaiting", who: "Inès · 4 pers.", info: "$41.00 · à encaisser" },
  { label: "T10", status: "free" },
  { label: "T11", status: "occupied", who: "Yanis · 2 pers.", info: "$24.00 · #2210" },
  { label: "T12", status: "free" },
];

const QrIcon = () => (
  <svg width="26" height="26" viewBox="0 0 24 24" fill="#1A1520">
    <path d="M3 3h6v6H3zM5 5v2h2V5zM15 3h6v6h-6zM17 5v2h2V5zM3 15h6v6H3zM5 17v2h2v-2zM13 13h3v3h-3zM18 13h3v3h-3zM13 18h3v3h-3zM18 18h3v3h-3z" />
  </svg>
);

export default function TablesPage() {
  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Tables</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>12 tables · 7 occupées</div>
        </div>
        <button style={{ display: "flex", alignItems: "center", gap: 9, padding: "0 18px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
          Ajouter une table
        </button>
      </div>

      {/* legend */}
      <div style={{ display: "flex", gap: 20, margin: "20px 0" }}>
        <Legend color={colors.success} label="Libre" />
        <Legend color={colors.brand} label="Occupée" />
        <Legend color={colors.amber} label="Attente de paiement" />
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "repeat(4,1fr)", gap: 18 }}>
        {TABLES.map((t) => {
          if (t.status === "free") {
            return (
              <div key={t.label} style={{ background: "#fff", borderRadius: 18, padding: 20, height: 150, position: "relative", boxShadow: "0 8px 22px rgba(23,19,28,.05)", border: "1.5px solid #E7F6EC" }}>
                <div style={{ font: "800 26px var(--font)", color: "#1A1520" }}>{t.label}</div>
                <div style={{ font: "500 12px var(--font)", color: colors.success, marginTop: 2 }}>Libre</div>
                <div style={{ position: "absolute", top: 16, right: 16, width: 46, height: 46, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
                  <QrIcon />
                </div>
                <div style={{ position: "absolute", bottom: 18, left: 20, font: "600 12px var(--font)", color: "#9A9299" }}>QR actif</div>
              </div>
            );
          }
          const bg = t.status === "occupied" ? colors.brand : colors.amber;
          const shadow = t.status === "occupied" ? "0 10px 24px rgba(244,104,46,.28)" : "0 10px 24px rgba(199,132,30,.24)";
          const badge = t.status === "occupied" ? "Occupée" : "Paiement";
          return (
            <div key={t.label} style={{ background: bg, borderRadius: 18, padding: 20, height: 150, position: "relative", boxShadow: shadow }}>
              <div style={{ font: "800 26px var(--font)", color: "#fff" }}>{t.label}</div>
              <div style={{ font: "500 12px var(--font)", color: "rgba(255,255,255,.88)", marginTop: 2 }}>{t.who}</div>
              <div style={{ position: "absolute", bottom: 18, left: 20, font: "600 12px var(--font)", color: "#fff" }}>{t.info}</div>
              <span style={{ position: "absolute", top: 18, right: 18, padding: "4px 10px", borderRadius: 9, background: "rgba(255,255,255,.24)", color: "#fff", font: "600 10px var(--font)" }}>{badge}</span>
            </div>
          );
        })}

        {/* add tile */}
        <div style={{ border: "2px dashed #D8D1CB", borderRadius: 18, height: 150, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9 }}>
          <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
          </div>
          <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Nouvelle table + QR</span>
        </div>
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
