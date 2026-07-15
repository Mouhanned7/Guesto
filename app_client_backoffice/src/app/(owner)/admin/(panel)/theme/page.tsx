import { colors } from "@/lib/theme";
import { IMG } from "@/data/images";

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };
const primary = ["#F4682E", "#2A6FDB", "#1F8A5B", "#8A4FBE"];
const secondary = ["#F8964F", "#15100c", "#FBC02D", "#E7DFD9"];

function Swatches({ colorsList }: { colorsList: string[] }) {
  return (
    <div style={{ display: "flex", gap: 9 }}>
      {colorsList.map((c, i) => (
        <span key={c} style={{ width: 30, height: 30, borderRadius: 9, background: c, boxShadow: i === 0 ? `0 0 0 2px #fff, 0 0 0 4px ${c}` : "none" }} />
      ))}
    </div>
  );
}

export default function ThemePage() {
  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Personnalisation</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>Apparence de l&apos;app client</div>
        </div>
        <button style={{ padding: "0 22px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>Publier le thème</button>
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "1.15fr 1fr", gap: 28, marginTop: 24 }}>
        {/* controls */}
        <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 16 }}>Couleurs</div>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 14 }}>
              <span style={{ font: "500 13px var(--font)", color: "#5C5560" }}>Couleur primaire</span>
              <Swatches colorsList={primary} />
            </div>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
              <span style={{ font: "500 13px var(--font)", color: "#5C5560" }}>Couleur secondaire</span>
              <Swatches colorsList={secondary} />
            </div>
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Logo</div>
            <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
              <div style={{ width: 72, height: 72, borderRadius: 18, background: "#15100c", display: "flex", alignItems: "center", justifyContent: "center" }}>
                <span style={{ font: "800 22px var(--font)", color: colors.brand }}>C</span>
              </div>
              <div style={{ flex: 1, height: 72, border: "2px dashed #D8D1CB", borderRadius: 16, display: "flex", alignItems: "center", justifyContent: "center", gap: 9 }}>
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="1.9"><path d="M12 15V3M8 7l4-4 4 4" /><path d="M4 15v4a2 2 0 002 2h12a2 2 0 002-2v-4" /></svg>
                <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Remplacer le logo</span>
              </div>
            </div>
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Police</div>
            <div style={{ display: "flex", gap: 11 }}>
              <div style={{ flex: 1, padding: 14, borderRadius: 13, border: `2px solid ${colors.brand}`, background: "#FCF6F2" }}>
                <div style={{ font: "700 18px var(--font)", color: "#1A1520" }}>Poppins</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>Actuelle</div>
              </div>
              <div style={{ flex: 1, padding: 14, borderRadius: 13, border: "1px solid #E4DFDA" }}>
                <div style={{ font: "700 18px Georgia, serif", color: "#1A1520" }}>Playfair</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>Serif élégant</div>
              </div>
              <div style={{ flex: 1, padding: 14, borderRadius: 13, border: "1px solid #E4DFDA" }}>
                <div style={{ font: "700 18px 'Courier New', monospace", color: "#1A1520" }}>Mono</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>Moderne</div>
              </div>
            </div>
          </div>
        </div>

        {/* live preview */}
        <div style={{ background: "#EDE8E3", borderRadius: 22, padding: 26, display: "flex", flexDirection: "column", alignItems: "center" }}>
          <div style={{ font: "600 12px var(--font)", color: "#9A9299", marginBottom: 16, alignSelf: "flex-start" }}>APERÇU · APP CLIENT</div>
          <div style={{ width: 240, height: 500, background: "#fff", borderRadius: 34, boxShadow: "0 20px 50px rgba(23,19,28,.22)", border: "7px solid #17131C", overflow: "hidden", position: "relative" }}>
            <div style={{ height: 150, background: "linear-gradient(160deg,#F4682E,#F8964F)", padding: 20, boxSizing: "border-box" }}>
              <div style={{ width: 34, height: 34, borderRadius: 10, background: "rgba(255,255,255,.22)", display: "flex", alignItems: "center", justifyContent: "center" }}>
                <span style={{ font: "800 15px var(--font)", color: "#fff" }}>C</span>
              </div>
              <div style={{ font: "700 18px var(--font)", color: "#fff", marginTop: 14 }}>Bonjour 👋</div>
              <div style={{ font: "500 11px var(--font)", color: "rgba(255,255,255,.85)" }}>Que désirez-vous ?</div>
            </div>
            <div style={{ padding: 16 }}>
              <div style={{ display: "flex", gap: 8, marginBottom: 14 }}>
                <span style={{ padding: "6px 12px", borderRadius: 12, background: colors.brand, color: "#fff", font: "600 10px var(--font)" }}>Plats</span>
                <span style={{ padding: "6px 12px", borderRadius: 12, background: "#F5F3F1", color: "#9A9299", font: "600 10px var(--font)" }}>Entrées</span>
              </div>
              {[{ name: "Biryani", price: "$12.00", img: IMG.biryani }, { name: "Butter Chicken", price: "$14.00", img: IMG.curry }].map((d) => (
                <div key={d.name} style={{ display: "flex", gap: 11, marginBottom: 12 }}>
                  <div style={{ width: 52, height: 52, borderRadius: 14, overflow: "hidden" }}>
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={d.img} alt={d.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                  </div>
                  <div style={{ flex: 1 }}>
                    <div style={{ font: "600 12px var(--font)", color: "#1A1520" }}>{d.name}</div>
                    <div style={{ font: "700 13px var(--font)", color: colors.brand, marginTop: 4 }}>{d.price}</div>
                  </div>
                </div>
              ))}
            </div>
            <div style={{ position: "absolute", left: 16, right: 16, bottom: 16, height: 44, borderRadius: 14, background: colors.brand, display: "flex", alignItems: "center", justifyContent: "center", font: "700 12px var(--font)", color: "#fff" }}>Voir mon panier</div>
          </div>
        </div>
      </div>
    </div>
  );
}
