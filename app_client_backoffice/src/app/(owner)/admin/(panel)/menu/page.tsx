import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { getAdminMenu, type AdminProduct } from "@/data/admin";
import { deleteCategory, toggleProductAvailability } from "@/lib/admin-actions";
import CategoryForm from "@/components/admin/CategoryForm";
import ProductForm from "@/components/admin/ProductForm";

const isOffer = (p: AdminProduct) => p.promoPrice !== null || !!p.badge;

export default async function MenuPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const activeCategory = typeof params.cat === "string" ? params.cat : "";
  const productParam = typeof params.produit === "string" ? params.produit : "";

  const { categories, products } = await getAdminMenu();
  const offers = products.filter(isOffer);
  const inactive = products.filter((p) => !p.available);
  const shown =
    activeCategory === "offres"
      ? offers
      : activeCategory === "inactifs"
        ? inactive
        : activeCategory
          ? products.filter((p) => p.categoryId === activeCategory)
          : products;

  const editedProduct =
    productParam && productParam !== "nouveau"
      ? products.find((p) => p.id === productParam) ?? null
      : null;
  const formOpen = productParam === "nouveau" || !!editedProduct;

  const railItem = (active: boolean): React.CSSProperties => ({
    display: "flex",
    alignItems: "center",
    gap: 10,
    padding: "11px 14px",
    borderRadius: 12,
    marginBottom: 4,
    background: active ? "#FCEAE2" : "transparent",
    color: active ? colors.brand : "#5C5560",
    font: "600 13px var(--font)",
  });

  const headerBtn: React.CSSProperties = {
    display: "flex",
    alignItems: "center",
    gap: 8,
    padding: "0 16px",
    height: 44,
    border: "1px solid #E4DFDA",
    borderRadius: 13,
    background: "#fff",
    color: "#5C5560",
    font: "600 13px var(--font)",
  };

  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Menu</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {products.length} produits · {categories.length} catégories · {offers.length} en offre
          </div>
        </div>
        <div style={{ display: "flex", gap: 11 }}>
          {/* exports — CSV téléchargé, PDF via la vue imprimable */}
          <a href="/admin/menu/export" title="Télécharger le menu en CSV (Excel)" style={headerBtn}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M12 3v12M7 10l5 5 5-5" /><path d="M4 17v2a2 2 0 002 2h12a2 2 0 002-2v-2" /></svg>
            CSV
          </a>
          <a href="/admin/imprimer-menu" target="_blank" title="Menu PDF présentable (imprimer / enregistrer en PDF)" style={headerBtn}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M6 9V3h12v6" /><rect x="4" y="9" width="16" height="8" rx="2" /><path d="M7 17h10v4H7z" /></svg>
            PDF
          </a>
          <CategoryForm />
          <Link href="/admin/menu?produit=nouveau" style={{ display: "flex", alignItems: "center", gap: 8, padding: "0 18px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
            Ajouter un produit
          </Link>
        </div>
      </div>

      <div style={{ display: "flex", gap: 24, marginTop: 22 }}>
        {/* category rail */}
        <div style={{ width: 210, flex: "none" }}>
          <Link href="/admin/menu" style={railItem(!activeCategory)}>
            Tout le menu
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: !activeCategory ? colors.brand : "#9A9299" }}>{products.length}</span>
          </Link>
          <Link href="/admin/menu?cat=offres" style={railItem(activeCategory === "offres")}>
            🏷️ Offres
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: activeCategory === "offres" ? colors.brand : "#9A9299" }}>{offers.length}</span>
          </Link>
          <Link href="/admin/menu?cat=inactifs" style={railItem(activeCategory === "inactifs")}>
            Inactifs
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: activeCategory === "inactifs" ? colors.brand : "#9A9299" }}>{inactive.length}</span>
          </Link>

          <div style={{ height: 1, background: "#ECE8E4", margin: "10px 6px" }} />

          {categories.map((c) => {
            const active = c.id === activeCategory;
            return (
              <div key={c.id} style={{ position: "relative" }}>
                <Link href={`/admin/menu?cat=${c.id}`} style={railItem(active)}>
                  {c.imageUrl ? (
                    /* eslint-disable-next-line @next/next/no-img-element */
                    <img loading="lazy" src={c.imageUrl} alt="" style={{ width: 24, height: 24, borderRadius: 7, objectFit: "cover", flex: "none" }} />
                  ) : c.emoji ? (
                    <span style={{ width: 24, textAlign: "center", flex: "none" }}>{c.emoji}</span>
                  ) : null}
                  <span style={{ overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>{c.name}</span>
                  <span style={{ marginLeft: "auto", font: `${active ? 600 : 500} 12px var(--font)`, color: active ? colors.brand : "#9A9299" }}>{c.count}</span>
                </Link>
                {active && (
                  <div style={{ position: "absolute", right: -6, top: -6, display: "flex", gap: 4 }}>
                    <CategoryForm category={c} />
                    {c.count === 0 && (
                      <form action={deleteCategory}>
                        <input type="hidden" name="id" value={c.id} />
                        <button type="submit" title="Supprimer cette catégorie vide" aria-label={`Supprimer ${c.name}`} style={{ width: 22, height: 22, borderRadius: 8, border: "none", cursor: "pointer", background: "#FDECEC", color: colors.danger, font: "700 12px var(--font)", lineHeight: 1 }}>
                          ×
                        </button>
                      </form>
                    )}
                  </div>
                )}
              </div>
            );
          })}
          <div style={{ font: "400 11px/1.5 var(--font)", color: "#B0A8AE", padding: "12px 14px 0" }}>
            Sélectionnez une catégorie pour la modifier (photo, nom) — supprimable uniquement vide.
          </div>
        </div>

        {/* product grid */}
        <div style={{ flex: 1, minWidth: 0 }}>
          {shown.length === 0 && (
            <div style={{ padding: "34px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
              {activeCategory === "offres"
                ? "Aucune offre — ajoutez un prix promo ou un badge à un produit existant."
                : activeCategory === "inactifs"
                  ? "Aucun produit inactif — l'interrupteur d'un produit le range ici sans le supprimer."
                  : "Aucun produit dans cette catégorie."}
            </div>
          )}
          <div style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18 }}>
            {shown.map((p) => (
              <div key={p.id} style={{ background: "#fff", borderRadius: 18, overflow: "hidden", boxShadow: "0 8px 22px rgba(23,19,28,.05)", opacity: p.available ? 1 : 0.82 }}>
                <Link href={`/admin/menu?${activeCategory ? `cat=${activeCategory}&` : ""}produit=${p.id}`} style={{ display: "block", height: 120, position: "relative" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img loading="lazy" decoding="async" src={p.image} alt={p.name} style={{ width: "100%", height: "100%", objectFit: "cover", filter: p.available ? "none" : "grayscale(.7)" }} />
                  <span style={{ position: "absolute", top: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: p.available ? "#E7F6EC" : "#F0EDEA", color: p.available ? "#1F9D5B" : "#8b8490", font: "600 10px var(--font)" }}>
                    {p.available ? "Actif" : "Inactif"}
                  </span>
                  {isOffer(p) && (
                    <span style={{ position: "absolute", bottom: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: colors.brand, color: "#fff", font: "700 10px var(--font)" }}>
                      {p.badge || "Offre"}
                    </span>
                  )}
                  <span style={{ position: "absolute", top: 12, right: 12, padding: "4px 10px", borderRadius: 9, background: "rgba(23,19,28,.55)", color: "#fff", font: "600 10px var(--font)" }}>
                    Modifier
                  </span>
                </Link>
                <div style={{ padding: 14 }}>
                  <div style={{ display: "flex", justifyContent: "space-between", alignItems: "start" }}>
                    <div style={{ font: "600 14px var(--font)", color: "#1A1520" }}>{p.name}</div>
                    {/* interrupteur actif/inactif — le produit reste en place, jamais supprimé */}
                    <form action={toggleProductAvailability}>
                      <input type="hidden" name="id" value={p.id} />
                      <input type="hidden" name="available" value={p.available ? "false" : "true"} />
                      <button
                        type="submit"
                        title={p.available ? "Rendre inactif (le produit reste conservé)" : "Réactiver le produit"}
                        aria-label={`Disponibilité de ${p.name}`}
                        style={{ width: 38, height: 22, borderRadius: 11, border: "none", cursor: "pointer", padding: 0, background: p.available ? colors.brand : "#D8D1CB", position: "relative", flex: "none" }}
                      >
                        <span style={{ position: "absolute", top: 2, [p.available ? "right" : "left"]: 2, width: 18, height: 18, borderRadius: "50%", background: "#fff" }} />
                      </button>
                    </form>
                  </div>
                  <div style={{ display: "flex", alignItems: "baseline", gap: 8, marginTop: 6 }}>
                    {p.promoPrice !== null ? (
                      <>
                        <span style={{ font: "700 15px var(--font)", color: colors.brand }}>{price(p.promoPrice)}</span>
                        <span style={{ font: "500 12px var(--font)", color: "#B0A8AE", textDecoration: "line-through" }}>{price(p.price)}</span>
                      </>
                    ) : (
                      <span style={{ font: "700 15px var(--font)", color: colors.brand }}>{price(p.price)}</span>
                    )}
                  </div>
                </div>
              </div>
            ))}

            {activeCategory !== "inactifs" && activeCategory !== "offres" && (
              <Link href="/admin/menu?produit=nouveau" style={{ border: "2px dashed #D8D1CB", borderRadius: 18, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9, minHeight: 190 }}>
                <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
                </div>
                <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Ajouter un produit</span>
              </Link>
            )}
          </div>
        </div>
      </div>

      {formOpen && (
        <ProductForm
          product={editedProduct}
          categories={categories}
          defaultCategoryId={
            activeCategory && activeCategory !== "offres" && activeCategory !== "inactifs"
              ? activeCategory
              : undefined
          }
        />
      )}
    </div>
  );
}
