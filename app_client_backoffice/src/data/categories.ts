import type { Category } from "@/lib/types";
import { createClient } from "@/lib/supabase/server";
import { getRestaurant } from "./restaurant";
import { IMG } from "./images";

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
  image: row.image_url ?? IMG.food1,
  count: Number(row.product_count) || 0,
});

/** Catégories actives du restaurant, ordonnées comme dans le back-office. */
export async function getCategories(): Promise<Category[]> {
  const supabase = await createClient();
  const restaurant = await getRestaurant();
  const { data, error } = await supabase
    .from("menu_categories")
    .select("id, slug, name, emoji, image_url, product_count")
    .eq("restaurant_id", restaurant.id)
    .eq("is_active", true)
    .order("sort_order");

  if (error) throw new Error(`Chargement des catégories impossible : ${error.message}`);
  return (data ?? []).map(toCategory);
}

export async function getCategory(slug: string): Promise<Category | undefined> {
  const categories = await getCategories();
  return categories.find((c) => c.slug === slug);
}
