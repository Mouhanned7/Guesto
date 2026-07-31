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
 * Produits « les plus demandés » pour la vitrine d'accueil (bulles flottantes).
 * Le client anonyme ne peut pas lire les order_items des autres (RLS) → on se
 * base sur les signaux publics : plats marqués `popular` d'abord, puis les plus
 * commentés / mieux notés. On ne garde que ceux qui ont une vraie photo.
 */
export async function getShowcaseProducts(limit = 6): Promise<Product[]> {
  const products = await getProducts();
  const withPhoto = products.filter(
    (p) => p.image && !p.image.includes("/img/food-1"),
  );
  const pool = withPhoto.length >= limit ? withPhoto : products;
  const ranked = [...pool].sort((a, b) => {
    const pop = Number(!!b.popular) - Number(!!a.popular);
    if (pop !== 0) return pop;
    if (b.reviewCount !== a.reviewCount) return b.reviewCount - a.reviewCount;
    return b.rating - a.rating;
  });
  return ranked.slice(0, limit);
}

/**
 * Produits « en offre » : ceux qui portent un badge promo défini côté
 * back-office (champ `badge`). C'est la source de l'encart « À la une » et de
 * la page /offres — dynamique et sans rien coder en dur.
 *
 * Le produit ÉTOILÉ au back-office (colonne `featured`, patch
 * supabase/offre-a-la-une.sql) passe en tête : c'est lui que l'encart met en
 * avant. Lecture défensive — sans le patch, la requête échoue en silence et
 * l'ordre du menu s'applique comme avant.
 */
export async function getOfferProducts(): Promise<Product[]> {
  const products = await getProducts();
  const offers = products.filter((p) => p.badge);
  if (offers.length < 2) return offers;

  const supabase = await createClient();
  const restaurant = await getRestaurant();
  const { data: feat } = await supabase
    .from("menu_products")
    .select("id")
    .eq("restaurant_id", restaurant.id)
    .eq("featured", true)
    .limit(1)
    .maybeSingle();
  if (feat?.id)
    offers.sort((a, b) => Number(b.id === feat.id) - Number(a.id === feat.id));
  return offers;
}

/** Produits d'une catégorie ; complète avec d'autres plats si elle est peu fournie. */
export async function getProductsByCategory(slug: string): Promise<Product[]> {
  const products = await getProducts();
  // Strictement les produits de cette catégorie : pas de repli sur le reste du
  // menu. Un repli faisait apparaître les mêmes plats dans toutes les
  // catégories — l'écran doit refléter le menu réel, quitte à être vide.
  return products.filter((p) => p.categorySlug === slug);
}
