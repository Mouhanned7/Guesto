import type { Product } from "@/lib/types";
import { createClient } from "@/lib/supabase/server";
import { getRestaurant } from "./restaurant";
import { IMG, toWebp } from "./images";

/**
 * Produit + toutes ses vidéos. Le type `Product` (partagé) ne porte qu'une
 * vidéo (`video`) ; on l'étend ici pour transporter la liste complète `videos`
 * jusqu'à la fiche produit, sans modifier le type partagé.
 */
export type ProductWithMedia = Product & { videos?: string[] };

/** Ligne de la vue `menu_products` (produits + slug catégorie + note agrégée). */
type MenuProductRow = {
  id: string;
  slug: string;
  name: string;
  tagline: string | null;
  description: string | null;
  price: number | string;
  image_url: string | null;
  gallery: string[] | null;
  video_url: string | null;
  ingredients: string[] | null;
  allergens: string[] | null;
  kcal: number | null;
  time_min: number | null;
  badge: string | null;
  popular: boolean;
  category_slug: string | null;
  avg_rating: number | string | null;
  review_count: number | string | null;
};

const SELECT =
  "id, slug, name, tagline, description, price, image_url, gallery, video_url, ingredients, allergens, kcal, time_min, badge, popular, category_slug, avg_rating, review_count";

const toProduct = (row: MenuProductRow): Product => ({
  id: row.id,
  slug: row.slug,
  name: row.name,
  categorySlug: row.category_slug ?? "",
  price: Number(row.price),
  rating: Number(row.avg_rating) || 4.5,
  reviewCount: Number(row.review_count) || 0,
  image: toWebp(row.image_url ?? IMG.food1),
  gallery: row.gallery?.length ? row.gallery.map(toWebp) : undefined,
  video: row.video_url ?? undefined,
  description: row.description ?? "",
  ingredients: row.ingredients ?? [],
  allergens: row.allergens ?? [],
  popular: row.popular || undefined,
  kcal: row.kcal ?? undefined,
  timeMin: row.time_min ?? undefined,
  badge: row.badge ?? undefined,
  tagline: row.tagline ?? undefined,
});

async function query() {
  const supabase = await createClient();
  const restaurant = await getRestaurant();
  return supabase
    .from("menu_products")
    .select(SELECT)
    .eq("restaurant_id", restaurant.id)
    .eq("is_available", true)
    .order("sort_order");
}

/** Tous les produits disponibles du restaurant. */
export async function getProducts(): Promise<Product[]> {
  const { data, error } = await query();
  if (error) throw new Error(`Chargement des produits impossible : ${error.message}`);
  return (data ?? []).map(toProduct);
}

export async function getProduct(slug: string): Promise<ProductWithMedia | undefined> {
  const supabase = await createClient();
  const restaurant = await getRestaurant();
  const { data, error } = await supabase
    .from("menu_products")
    .select(SELECT)
    .eq("restaurant_id", restaurant.id)
    .eq("slug", slug)
    .maybeSingle();
  if (error) throw new Error(`Chargement du produit impossible : ${error.message}`);
  if (!data) return undefined;

  const product = toProduct(data);

  // Lecture DÉFENSIVE des vidéos multiples (colonne `videos` ajoutée par
  // supabase/product-media.sql). Requête séparée entourée d'un try/catch : si
  // la colonne n'existe pas encore, on retombe sur [] et la fiche continue de
  // fonctionner avec la seule vidéo principale (video_url).
  let extraVideos: string[] = [];
  try {
    const { data: row, error: vErr } = await supabase
      .from("products")
      .select("videos")
      .eq("restaurant_id", restaurant.id)
      .eq("slug", slug)
      .maybeSingle();
    if (!vErr && row && Array.isArray((row as { videos?: string[] | null }).videos))
      extraVideos = (row as { videos: string[] }).videos;
  } catch {
    /* colonne `videos` absente → dégradation gracieuse */
  }

  // Union avec la vidéo principale (video_url), sans doublon, ordre préservé.
  const videos = [...new Set([product.video, ...extraVideos].filter((v): v is string => !!v))];
  return { ...product, videos: videos.length ? videos : undefined };
}

export async function getPopularProducts(): Promise<Product[]> {
  const products = await getProducts();
  return products.filter((p) => p.popular);
}

/**
 * Produits « en offre » : ceux qui portent un badge promo défini côté
 * back-office (champ `badge`). C'est la source de l'encart « À la une » et de
 * la page /offres — dynamique et sans rien coder en dur.
 */
export async function getOfferProducts(): Promise<Product[]> {
  const products = await getProducts();
  return products.filter((p) => p.badge);
}

/** Produits d'une catégorie ; complète avec d'autres plats si elle est peu fournie. */
export async function getProductsByCategory(slug: string): Promise<Product[]> {
  const products = await getProducts();
  const list = products.filter((p) => p.categorySlug === slug);
  return list.length ? list : products.slice(0, 6);
}
