import type { Product } from "@/lib/types";
import { createClient } from "@/lib/supabase/server";
import { IMG } from "./images";

/**
 * Favoris de l'utilisateur courant (compte ou invité anonyme).
 * Sans session → aucun favori. La table `favorites` (voir supabase/favorites.sql)
 * lie profile_id ↔ product_id ; on rejoint la vue `menu_products` pour l'affichage.
 */

type FavRow = {
  product_id: string;
  product: {
    id: string;
    slug: string;
    name: string;
    price: number | string;
    image_url: string | null;
    category_slug: string | null;
    avg_rating: number | string | null;
    review_count: number | string | null;
  } | null;
};

const toProduct = (row: FavRow): Product | null => {
  const p = row.product;
  if (!p) return null;
  return {
    id: p.id,
    slug: p.slug,
    name: p.name,
    categorySlug: p.category_slug ?? "",
    price: Number(p.price),
    rating: Number(p.avg_rating) || 4.5,
    reviewCount: Number(p.review_count) || 0,
    image: p.image_url ?? IMG.food1,
    description: "",
    ingredients: [],
    allergens: [],
  };
};

/** Liste des plats favoris (Product[]) de l'utilisateur courant. */
export async function getFavorites(): Promise<Product[]> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return [];

  const { data, error } = await supabase
    .from("favorites")
    .select(
      "product_id, product:menu_products!inner(id, slug, name, price, image_url, category_slug, avg_rating, review_count)",
    )
    .eq("profile_id", user.id)
    .order("created_at", { ascending: false });

  // Table absente (migration favorites.sql pas encore exécutée) → liste vide.
  if (error) return [];

  return (data as unknown as FavRow[]).map(toProduct).filter((p): p is Product => p !== null);
}

/** Ensemble des product_id favoris (pour cocher les cœurs dans les listes). */
export async function getFavoriteIds(): Promise<Set<string>> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return new Set();

  const { data } = await supabase.from("favorites").select("product_id").eq("profile_id", user.id);
  return new Set((data ?? []).map((r) => r.product_id as string));
}

/** Un produit donné est-il dans les favoris de l'utilisateur courant ? */
export async function isFavorite(productId: string): Promise<boolean> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return false;

  const { data } = await supabase
    .from("favorites")
    .select("product_id")
    .eq("profile_id", user.id)
    .eq("product_id", productId)
    .maybeSingle();
  return Boolean(data);
}
