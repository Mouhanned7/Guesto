import Link from "next/link";
import { getAdminMenu, getOwner, getRestaurantTheme } from "@/data/admin";
import { price } from "@/lib/format";
import PrintButton from "@/components/admin/PrintButton";

/**
 * Vue imprimable du menu (export « PDF » via Imprimer → Enregistrer en PDF).
 * Hors du groupe (panel) : pas de sidebar — un document propre aux couleurs
 * du restaurant, groupé par catégorie, avec prix promo et badges.
 */
export default async function PrintMenuPage() {
  const [owner, { categories, products }, theme] = await Promise.all([
    getOwner(),
    getAdminMenu(),
    getRestaurantTheme(),
  ]);

  const active = products.filter((p) => p.available);
  const byCategory = [
    ...categories
      .map((c) => ({ ...c, items: active.filter((p) => p.categoryId === c.id) }))
      .filter((c) => c.items.length > 0),
    ...(active.some((p) => !p.categoryId)
      ? [{ id: "autres", name: "Autres", emoji: "", imageUrl: "", count: 0, items: active.filter((p) => !p.categoryId) }]
      : []),
  ];
  const today = new Date().toLocaleDateString("fr-FR", { day: "numeric", month: "long", year: "numeric" });

  return (
    <div style={{ minHeight: "100dvh", background: "#F5F3F1", fontFamily: "var(--font)" }}>
      <style>{`
        @media print {
          .no-print { display: none !important; }
          .print-sheet { box-shadow: none !important; margin: 0 !important; border-radius: 0 !important; }
          body { background: #fff !important; }
          .menu-category { break-inside: avoid; }
        }
      `}</style>

      {/* toolbar (masquée à l'impression) */}
      <div className="no-print" style={{ display: "flex", alignItems: "center", justifyContent: "space-between", maxWidth: 800, margin: "0 auto", padding: "22px 20px 0" }}>
        <Link href="/admin/menu" style={{ display: "flex", alignItems: "center", gap: 8, font: "600 13px var(--font)", color: "#5C5560" }}>
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2"><path d="M15 6l-6 6 6 6" /></svg>
          Retour au menu
        </Link>
        <PrintButton />
      </div>

      {/* document */}
      <div className="print-sheet" style={{ maxWidth: 800, margin: "18px auto 40px", background: "#fff", borderRadius: 22, boxShadow: "0 20px 50px rgba(23,19,28,.1)", overflow: "hidden" }}>
        {/* entête aux couleurs du restaurant */}
        <div style={{ background: `linear-gradient(150deg, ${theme.primary}, ${theme.secondary})`, padding: "42px 48px", color: "#fff" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 18 }}>
            {theme.logoUrl && (
              /* eslint-disable-next-line @next/next/no-img-element */
              <img src={theme.logoUrl} alt="" style={{ width: 62, height: 62, borderRadius: 16, objectFit: "cover", background: "rgba(255,255,255,.2)" }} />
            )}
            <div>
              <div style={{ font: "800 34px var(--font)" }}>{owner.restaurantName}</div>
              <div style={{ font: "500 14px var(--font)", opacity: 0.9, marginTop: 4 }}>Notre carte · {today}</div>
            </div>
          </div>
        </div>

        <div style={{ padding: "36px 48px 46px" }}>
          {byCategory.map((c) => (
            <div key={c.id} className="menu-category" style={{ marginBottom: 34 }}>
              <div style={{ display: "flex", alignItems: "center", gap: 10, borderBottom: `2.5px solid ${theme.primary}`, paddingBottom: 8 }}>
                {c.emoji && <span style={{ fontSize: 20 }}>{c.emoji}</span>}
                <span style={{ font: "700 21px var(--font)", color: "#1A1520" }}>{c.name}</span>
              </div>

              <div style={{ marginTop: 14, display: "flex", flexDirection: "column", gap: 13 }}>
                {c.items.map((p) => (
                  <div key={p.id} style={{ display: "flex", alignItems: "baseline", gap: 12 }}>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <span style={{ font: "600 15px var(--font)", color: "#1A1520" }}>{p.name}</span>
                      {p.badge && (
                        <span style={{ marginLeft: 9, padding: "2px 9px", borderRadius: 8, background: theme.primary, color: "#fff", font: "700 10px var(--font)", verticalAlign: "2px" }}>
                          {p.badge}
                        </span>
                      )}
                      {(p.tagline || p.ingredients.length > 0) && (
                        <div style={{ font: "400 12px/1.5 var(--font)", color: "#9A9299", marginTop: 3 }}>
                          {p.tagline || p.ingredients.join(" · ")}
                        </div>
                      )}
                    </div>
                    <div style={{ flex: "none", textAlign: "right" }}>
                      {p.promoPrice !== null ? (
                        <>
                          <span style={{ font: "500 12px var(--font)", color: "#B0A8AE", textDecoration: "line-through", marginRight: 8 }}>{price(p.price)}</span>
                          <span style={{ font: "700 15px var(--font)", color: theme.primary }}>{price(p.promoPrice)}</span>
                        </>
                      ) : (
                        <span style={{ font: "700 15px var(--font)", color: "#1A1520" }}>{price(p.price)}</span>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            </div>
          ))}

          <div style={{ textAlign: "center", font: "500 11px var(--font)", color: "#B0A8AE", marginTop: 30 }}>
            Menu généré avec Guesto · www.guesto-service.com
          </div>
        </div>
      </div>
    </div>
  );
}
