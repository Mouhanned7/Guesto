import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import { getAdminTables } from "@/data/admin";
import { colors } from "@/lib/theme";

const QrIcon = () => (
  <svg width="26" height="26" viewBox="0 0 24 24" fill="#1A1520">
    <path d="M3 3h6v6H3zM5 5v2h2V5zM15 3h6v6h-6zM17 5v2h2V5zM3 15h6v6H3zM5 17v2h2v-2zM13 13h3v3h-3zM18 13h3v3h-3zM13 18h3v3h-3zM18 18h3v3h-3z" />
  </svg>
);

export default async function TablesPage() {
  const tables = await getAdminTables();
  const occupied = tables.filter((t) => t.status !== "free").length;

  return (
    <div>
      <RealtimeRefresher table="orders" />
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Tables</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {tables.length} tables · {occupied} occupée{occupied > 1 ? "s" : ""}
          </div>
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
        {tables.map((t) => {
          if (t.status === "free") {
            return (
              <div key={t.id} style={{ background: "#fff", borderRadius: 18, padding: 20, height: 150, position: "relative", boxShadow: "0 8px 22px rgba(23,19,28,.05)", border: "1.5px solid #E7F6EC" }}>
                <div style={{ font: "800 26px var(--font)", color: "#1A1520" }}>{t.label}</div>
                <div style={{ font: "500 12px var(--font)", color: colors.success, marginTop: 2 }}>Libre · {t.seats} places</div>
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
            <div key={t.id} style={{ background: bg, borderRadius: 18, padding: 20, height: 150, position: "relative", boxShadow: shadow }}>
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
