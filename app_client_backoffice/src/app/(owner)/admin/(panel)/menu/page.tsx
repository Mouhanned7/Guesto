import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { getAdminMenu } from "@/data/admin";

export default async function MenuPage() {
  const { categories, products } = await getAdminMenu();
  const activeCategory = categories[0]?.id ?? null;
  const shown = activeCategory
    ? products.filter((p) => p.categoryId === activeCategory)
    : products;

  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Menu</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {products.length} produits · {categories.length} catégories
          </div>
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
          {categories.map((c, i) => (
            <div key={c.id} style={{ display: "flex", alignItems: "center", gap: 10, padding: "11px 14px", borderRadius: 12, marginBottom: 4, background: i === 0 ? "#FCEAE2" : "transparent", color: i === 0 ? colors.brand : "#5C5560", font: "600 13px var(--font)" }}>
              {c.name}
              <span style={{ marginLeft: "auto", font: `${i === 0 ? 600 : 500} 12px var(--font)`, color: i === 0 ? colors.brand : "#9A9299" }}>{c.count}</span>
            </div>
          ))}
        </div>

        {/* product grid */}
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18 }}>
            {shown.map((p) => (
              <div key={p.id} style={{ background: "#fff", borderRadius: 18, overflow: "hidden", boxShadow: "0 8px 22px rgba(23,19,28,.05)" }}>
                <div style={{ height: 120, position: "relative" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={p.image} alt={p.name} style={{ width: "100%", height: "100%", objectFit: "cover", filter: p.available ? "none" : "grayscale(.5)" }} />
                  <span style={{ position: "absolute", top: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: p.available ? "#E7F6EC" : "#FDECEC", color: p.available ? "#1F9D5B" : colors.danger, font: "600 10px var(--font)" }}>
                    {p.available ? "Actif" : "En rupture"}
                  </span>
                </div>
                <div style={{ padding: 14 }}>
                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "start" }}>
                    <div style={{ font: "600 14px var(--font)", color: "#1A1520" }}>{p.name}</div>
                    <div style={{ width: 38, height: 22, borderRadius: 11, background: p.available ? colors.brand : "#D8D1CB", position: "relative", flex: "none" }}>
                      <span style={{ position: "absolute", top: 2, [p.available ? "right" : "left"]: 2, width: 18, height: 18, borderRadius: "50%", background: "#fff" }} />
                    </div>
                  </div>
                  <div style={{ font: "700 15px var(--font)", color: colors.brand, marginTop: 6 }}>{price(p.price)}</div>
                </div>
              </div>
            ))}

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
