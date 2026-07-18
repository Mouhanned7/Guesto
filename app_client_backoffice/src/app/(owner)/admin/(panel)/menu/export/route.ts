import { getAdminMenu, getOwner } from "@/data/admin";

/**
 * Export CSV du menu (séparateur « ; » + BOM UTF-8 → ouverture directe dans
 * Excel/LibreOffice en français). Réservé à l'owner connecté (getOwner).
 */
export async function GET() {
  let owner;
  try {
    owner = await getOwner();
  } catch {
    return new Response("Non autorisé", { status: 401 });
  }

  const { categories, products } = await getAdminMenu();
  const catName = new Map(categories.map((c) => [c.id, c.name]));

  const header = [
    "Catégorie",
    "Produit",
    "Prix (DT)",
    "Prix promo (DT)",
    "Badge",
    "Statut",
    "Ingrédients",
    "Accroche",
    "Description",
  ];
  const rows = products.map((p) => [
    (p.categoryId && catName.get(p.categoryId)) || "Sans catégorie",
    p.name,
    p.price.toFixed(3),
    p.promoPrice !== null ? p.promoPrice.toFixed(3) : "",
    p.badge,
    p.available ? "Actif" : "Inactif",
    p.ingredients.join(", "),
    p.tagline,
    p.description,
  ]);

  const esc = (v: string) => `"${v.replace(/"/g, '""')}"`;
  const csv =
    "\uFEFF" + [header, ...rows].map((r) => r.map((v) => esc(String(v))).join(";")).join("\r\n");

  const slug = owner.restaurantName
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/(^-|-$)/g, "");

  return new Response(csv, {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename="menu-${slug || "guesto"}.csv"`,
    },
  });
}
