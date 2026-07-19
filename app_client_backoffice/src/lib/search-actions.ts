"use server";

import { createClient } from "@/lib/supabase/server";
import { getOwner } from "@/data/admin";

/**
 * Recherche globale du back-office owner (barre du haut →
 * src/components/admin/AdminSearch.tsx). Tout est filtré par le restaurant du
 * propriétaire connecté (RLS + scoping explicite par restaurant_id), comme le
 * reste de la couche data. On cherche en parallèle :
 *   - produits    : products.name ilike
 *   - catégories  : categories.name ilike
 *   - tables      : tables.label ilike
 *   - commandes   : orders.order_number = <nombre> (si la requête est un numéro)
 */

export interface SearchProductHit {
  id: string;
  name: string;
  image: string;
  price: number;
  href: string;
}
export interface SearchCategoryHit {
  id: string;
  name: string;
  emoji: string;
  count: number;
  href: string;
}
export interface SearchTableHit {
  id: string;
  label: string;
  href: string;
}
export interface SearchOrderHit {
  id: string;
  number: number;
  table: string;
  status: string;
  href: string;
}

export interface SearchResults {
  query: string;
  products: SearchProductHit[];
  categories: SearchCategoryHit[];
  tables: SearchTableHit[];
  orders: SearchOrderHit[];
  total: number;
}

// Statuts commande → libellé français (aligné sur src/data/admin.ts).
const STATUS_FR: Record<string, string> = {
  pending_confirmation: "en attente",
  confirmed: "confirmée",
  preparing: "en préparation",
  served: "servie",
  paid: "payée",
  cancelled: "annulée",
};

/** Échappe les métacaractères ilike (%, _) saisis par l'utilisateur. */
function escapeLike(s: string): string {
  return s.replace(/[%_]/g, (m) => `\\${m}`);
}

export async function searchAdmin(query: string): Promise<SearchResults> {
  const q = query.trim();
  const empty: SearchResults = { query: q, products: [], categories: [], tables: [], orders: [], total: 0 };
  if (!q) return empty;

  const supabase = await createClient();
  const owner = await getOwner();
  const rid = owner.restaurantId;
  const like = `%${escapeLike(q)}%`;
  const asNumber = /^\d+$/.test(q) ? Number(q) : null;

  const [prodRes, catRes, tableRes, orderRes, catCountRes] = await Promise.all([
    supabase
      .from("products")
      .select("id, name, image_url, price, category_id")
      .eq("restaurant_id", rid)
      .ilike("name", like)
      .order("name")
      .limit(6),
    supabase
      .from("categories")
      .select("id, name, emoji")
      .eq("restaurant_id", rid)
      .ilike("name", like)
      .order("name")
      .limit(5),
    supabase
      .from("tables")
      .select("id, label")
      .eq("restaurant_id", rid)
      .eq("is_active", true)
      .ilike("label", like)
      .order("label")
      .limit(6),
    asNumber !== null
      ? supabase
          .from("orders")
          .select("id, order_number, status, tables ( label )")
          .eq("restaurant_id", rid)
          .eq("order_number", asNumber)
          .neq("status", "selection")
          .order("created_at", { ascending: false })
          .limit(6)
      : Promise.resolve({ data: [] as unknown[], error: null }),
    // nb de produits par catégorie trouvée (compteur affiché dans le résultat)
    supabase.from("products").select("category_id").eq("restaurant_id", rid),
  ]);

  const products: SearchProductHit[] = (prodRes.data ?? []).map((p) => ({
    id: p.id,
    name: p.name,
    image: p.image_url ?? "",
    price: Number(p.price),
    href: `/admin/menu?produit=${p.id}`,
  }));

  const countByCat = new Map<string, number>();
  for (const row of (catCountRes.data ?? []) as { category_id: string | null }[]) {
    if (row.category_id) countByCat.set(row.category_id, (countByCat.get(row.category_id) ?? 0) + 1);
  }
  const categories: SearchCategoryHit[] = (catRes.data ?? []).map((c) => ({
    id: c.id,
    name: c.name,
    emoji: c.emoji ?? "",
    count: countByCat.get(c.id) ?? 0,
    href: `/admin/menu?cat=${c.id}`,
  }));

  const tables: SearchTableHit[] = (tableRes.data ?? []).map((t) => ({
    id: t.id,
    label: t.label,
    href: `/admin/tables?table=${t.id}`,
  }));

  type OrderRow = {
    id: string;
    order_number: number | null;
    status: string;
    tables: { label: string } | null;
  };
  const orders: SearchOrderHit[] = ((orderRes.data ?? []) as unknown as OrderRow[]).map((o) => ({
    id: o.id,
    number: o.order_number ?? 0,
    table: o.tables?.label ?? "—",
    status: STATUS_FR[o.status] ?? o.status,
    href: `/admin/tables?commande=${o.id}`,
  }));

  return {
    query: q,
    products,
    categories,
    tables,
    orders,
    total: products.length + categories.length + tables.length + orders.length,
  };
}
