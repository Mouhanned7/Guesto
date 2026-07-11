import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { getProduct } from "@/data/products";

const CATS = [
  { name: "Plats", count: 14, active: true },
  { name: "Entrées", count: 8, active: false },
  { name: "Boissons", count: 6, active: false },
  { name: "Desserts", count: 4, active: false },
];

const MENU = [
  { slug: "hyderabadi-biryani", active: true },
  { slug: "butter-chicken", active: true },
  { slug: "shrimp-noodles", active: false },
  { slug: "margherita-pizza", active: true },
  { slug: "veg-samosa", active: true },
];

export default function MenuPage() {
  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Menu</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>32 produits · 4 catégories</div>
        </div>
        <div style={{ display: "flex", gap: 11 }}>
          <button style={{ padding: "0 16px", height: 44, border: "1px solid #E4DFDA", borderRadius: 13, background: "#fff", color: "#5C5560", font: "600 13px var(--font)" }}>Ajouter une catégorie</button>
          <button style={{ display: "flex", alignItems: "center", gap: 8, padding: "0 18px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
            Ajouter un produit
          </button>
        </div>
      </div>

      <div style={{ display: "flex", gap: 24, marginTop: 22 }}>
        {/* category rail */}
        <div style={{ width: 200, flex: "none" }}>
          {CATS.map((c) => (
            <div key={c.name} style={{ display: "flex", alignItems: "center", gap: 10, padding: "11px 14px", borderRadius: 12, marginBottom: 4, background: c.active ? "#FCEAE2" : "transparent", color: c.active ? colors.brand : "#5C5560", font: "600 13px var(--font)" }}>
              {c.name}
              <span style={{ marginLeft: "auto", font: `${c.active ? 600 : 500} 12px var(--font)`, color: c.active ? colors.brand : "#9A9299" }}>{c.count}</span>
            </div>
          ))}
        </div>

        {/* product grid */}
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18 }}>
            {MENU.map(({ slug, active }) => {
              const p = getProduct(slug)!;
              return (
                <div key={slug} style={{ background: "#fff", borderRadius: 18, overflow: "hidden", boxShadow: "0 8px 22px rgba(23,19,28,.05)" }}>
                  <div style={{ height: 120, position: "relative" }}>
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={p.image} alt={p.name} style={{ width: "100%", height: "100%", objectFit: "cover", filter: active ? "none" : "grayscale(.5)" }} />
                    <span style={{ position: "absolute", top: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: active ? "#E7F6EC" : "#FDECEC", color: active ? "#1F9D5B" : colors.danger, font: "600 10px var(--font)" }}>
                      {active ? "Actif" : "En rupture"}
                    </span>
                  </div>
                  <div style={{ padding: 14 }}>
                    <div style={{ display: "flex", justifyContent: "space-between", alignItems: "start" }}>
                      <div style={{ font: "600 14px var(--font)", color: "#1A1520" }}>{p.name}</div>
                      <div style={{ width: 38, height: 22, borderRadius: 11, background: active ? colors.brand : "#D8D1CB", position: "relative", flex: "none" }}>
                        <span style={{ position: "absolute", top: 2, [active ? "right" : "left"]: 2, width: 18, height: 18, borderRadius: "50%", background: "#fff" }} />
                      </div>
                    </div>
                    <div style={{ font: "700 15px var(--font)", color: colors.brand, marginTop: 6 }}>{price(p.price)}</div>
                  </div>
                </div>
              );
            })}

            <div style={{ border: "2px dashed #D8D1CB", borderRadius: 18, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9, minHeight: 190 }}>
              <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
              </div>
              <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Ajouter un produit</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
