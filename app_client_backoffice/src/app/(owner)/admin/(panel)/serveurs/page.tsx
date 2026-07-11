import Link from "next/link";
import { colors } from "@/lib/theme";
import { adminServers } from "@/data/admin";

const CAREER: Record<string, number> = { sofiane: 210, nadia: 178, yasmine: 143, mehdi: 98, ines: 87 };
const INITIAL: Record<string, string> = { sofiane: "R.", nadia: "K.", yasmine: "T.", mehdi: "A.", ines: "D." };

export default function ServersPage() {
  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Serveurs</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>5 serveurs actifs</div>
        </div>
        <Link href="/admin/serveurs/ajouter" style={{ display: "flex", alignItems: "center", gap: 9, padding: "0 18px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
          Ajouter un serveur
        </Link>
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18, marginTop: 24 }}>
        {adminServers.map((s) => (
          <div key={s.id} style={{ background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}>
            <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={s.avatar} alt={s.name} style={{ width: 58, height: 58, borderRadius: 16, objectFit: "cover" }} />
              <div>
                <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{s.name} {INITIAL[s.id]}</div>
                <div style={{ display: "flex", alignItems: "center", gap: 4, marginTop: 3 }}>
                  <svg width="14" height="14" viewBox="0 0 24 24" fill={colors.star}><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>
                  <span style={{ font: "600 13px var(--font)", color: "#1A1520" }}>{s.rating.toFixed(1)}</span>
                  <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>· {CAREER[s.id]} cmd</span>
                </div>
              </div>
            </div>
            <div style={{ marginTop: 16, paddingTop: 16, borderTop: "1px solid #F0ECE8" }}>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginBottom: 8 }}>TABLES ASSIGNÉES</div>
              <div style={{ display: "flex", gap: 6, flexWrap: "wrap" }}>
                {s.tables.map((t) => (
                  <span key={t} style={{ padding: "5px 11px", borderRadius: 9, background: "#FCEAE2", color: colors.brand, font: "600 11px var(--font)" }}>{t}</span>
                ))}
              </div>
            </div>
          </div>
        ))}

        <Link href="/admin/serveurs/ajouter" style={{ border: "2px dashed #D8D1CB", borderRadius: 18, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9, minHeight: 180 }}>
          <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
          </div>
          <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Ajouter un serveur</span>
        </Link>
      </div>
    </div>
  );
}
