import type { Category } from "@/lib/types";
import { cache } from "react";
import { unstable_cache } from "next/cache";
import { publicClient } from "@/lib/supabase/public";
import { getRestaurant } from "./restaurant";
import { letterBadge, toWebp } from "./images";

type MenuCategoryRow = {
  id: string;
  slug: string;
  name: string;
  emoji: string | null;
  image_url: string | null;
  product_count: number;
};

const toCategory = (row: MenuCategoryRow): Category => ({
  id: row.id,
  slug: row.slug,
  name: row.name,
  emoji: row.emoji ?? "🍽️",
  // Catégorie sans photo → pastille avec son initiale (jamais le logo Guesto).
  image: row.image_url ? toWebp(row.image_url) : letterBadge(row.name),
  count: Number(row.product_count) || 0,
});

/** Tag d'invalidation du menu public d'un restaurant — révoqué par le CRUD
 *  catégories/produits du back-office (admin-actions). */
export const menuTag = (restaurantId: string) => `menu-${restaurantId}`;

// Catégories servies depuis le cache de données Next entre deux navigations
// (elles ne changent que depuis le back-office, qui invalide le tag). Client
// anon sans cookies (contrainte unstable_cache) — la liste est publique.
// Repli 5 min pour les modifications faites hors back-office (SQL direct…).
const fetchCategories = (restaurantId: string) =>
  unstable_cache(
    async () => {
      const { data, error } = await publicClient
        .from("menu_categories")
        .select("id, slug, name, emoji, image_url, product_count")
        .eq("restaurant_id", restaurantId)
        .eq("is_active", true)
        .order("sort_order");
      if (error) throw new Error(`Chargement des catégories impossible : ${error.message}`);
      return (data ?? []) as MenuCategoryRow[];
    },
    ["menu-categories", restaurantId],
    { tags: [menuTag(restaurantId)], revalidate: 300 },
  )();

/** Catégories actives du restaurant, ordonnées comme dans le back-office.
 *  cache() : dédupliqué par rendu (page + getCategory partagent la requête). */
export const getCategories = cache(async (): Promise<Category[]> => {
  const restaurant = await getRestaurant();
  return (await fetchCategories(restaurant.id)).map(toCategory);
});

export async function getCategory(slug: string): Promise<Category | undefined> {
  const categories = await getCategories();
  return categories.find((c) => c.slug === slug);
}
