import type { Product } from "@/lib/types";
import { cache } from "react";
import { unstable_cache } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { publicClient } from "@/lib/supabase/public";
import { getRestaurant } from "./restaurant";
import { menuTag } from "./categories";
import { IMG, toWebp } from "./images";

/**
 * Produit + toutes ses vidéos. Le type `Product` (partagé) ne porte qu'une
 * vidéo (`video`) ; on l'étend ici pour transporter la liste complète `videos`
 * jusqu'à la fiche produit, sans modifier le type partagé.
 */
export type ProductWithMedia = Product & {
  videos?: string[];
  /** Rang de l'offre voulu par le back-office — 0 = l'offre de l'accueil.
   *  undefined tant que supabase/offres-ordre.sql n'est pas joué. */
  offerRank?: number;
};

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
  // Sans avis : 0 (étoiles vides) — pas de note fictive.
  rating: Number(row.avg_rating) || 0,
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

/**
 * Le menu, servi depuis le cache de données de Next.
 *
 * Il ne change que depuis le back-office, qui révoque `menuTag` à chaque
 * modification — inutile de le redemander à Supabase à chaque ouverture d'une
 * catégorie ou d'une fiche produit (250 à 400 ms l'aller-retour). Repli de
 * 5 minutes pour les changements faits hors back-office (SQL direct).
 *
 * `publicClient` et non le client à cookies : `unstable_cache` interdit la
 * lecture des cookies, et le menu est public de toute façon (la RLS l'ouvre à
 * `anon`). Même choix que pour les catégories.
 */
const fetchProducts = (restaurantId: string) =>
  unstable_cache(
    async () => {
      const { data, error } = await publicClient
        .from("menu_products")
        .select(SELECT)
        .eq("restaurant_id", restaurantId)
        .eq("is_available", true)
        .order("sort_order");
      if (error) throw new Error(`Chargement des produits impossible : ${error.message}`);

      // Une catégorie MASQUÉE depuis le back-office emporte ses produits. La
      // vue `menu_products` ne connaît que `is_available` (le produit), pas
      // `is_active` (la catégorie) : sans ce filtre, masquer « Cocktails »
      // ferait disparaître l'onglet mais laisserait les cocktails commandables
      // depuis « Tout le menu », la recherche et les suggestions.
      const { data: hiddenCats } = await publicClient
        .from("categories")
        .select("slug")
        .eq("restaurant_id", restaurantId)
        .eq("is_active", false);
      const hidden = new Set((hiddenCats ?? []).map((c) => c.slug as string));

      const rows = ((data ?? []) as MenuProductRow[]).filter(
        (r) => !r.category_slug || !hidden.has(r.category_slug),
      );

      // Vidéos (product-media.sql) et types au choix (product-variants.sql),
      // dans le MÊME cache que le menu : la fiche produit se sert ici sans
      // toucher au réseau. Lecture DÉFENSIVE — la vue `menu_products` ne porte
      // pas ces colonnes, et chacun des deux patchs peut manquer : on retente
      // sans la colonne fautive, et le menu continue de servir quoi qu'il
      // arrive. Coût amorti par le cache (mêmes 5 minutes que le menu).
      // UNE requête par colonne : chacun des trois patchs (product-media,
      // product-variants, product-supplements) peut manquer indépendamment —
      // une requête combinée échouerait en bloc dès qu'une colonne est
      // absente. Trois lectures en parallèle, amorties par le cache.
      type Supp = { name: string; price: number };
      const readCol = async <T,>(col: string): Promise<Map<string, T>> => {
        const map = new Map<string, T>();
        const { data: rowsCol, error } = await publicClient
          .from("products")
          .select(`id, ${col}`)
          .eq("restaurant_id", restaurantId)
          .not(col, "is", null);
        if (!error && rowsCol)
          for (const r of rowsCol as unknown as ({ id: string } & Record<string, T>)[]) {
            const v = r[col];
            if (Array.isArray(v) && v.length) map.set(r.id, v);
          }
        return map;
      };
      // Les CINQ lectures de colonnes partent ensemble : aucune ne dépend
      // d'une autre, et chaque aller-retour Supabase coûte 120-200 ms. Le rang
      // des offres attendait les trois autres pour rien.
      const [videosById, variantsById, suppsById, ranksRes, promosRes, prixRes] =
        await Promise.all([
        readCol<string[]>("videos"),
        readCol<string[]>("variants"),
        readCol<Supp[]>("supplements"),
        // Ordre des offres (supabase/offres-ordre.sql). Colonne SCALAIRE —
        // `readCol` ne sait lire que des tableaux, d'où la requête à part.
        // Sans le patch, aucun rang : les offres gardent l'ordre du menu.
        publicClient
          .from("products")
          .select("id, offer_rank")
          .eq("restaurant_id", restaurantId)
          .not("offer_rank", "is", null),
        // PRIX D'OFFRE. Lu sur la TABLE et non sur la vue : `menu_products`
        // est un `select p.*`, et PostgreSQL fige la liste des colonnes d'une
        // vue à sa création — une vue créée avant `promo_price` ne le verra
        // jamais. C'est le piège qui avait déjà coûté `menu_only`.
        publicClient
          .from("products")
          .select("id, promo_price")
          .eq("restaurant_id", restaurantId)
          .not("promo_price", "is", null),
        // PRIX EFFECTIF — celui que la base facturera vraiment : carte, offre
        // ou HAPPY HOUR, le plus bas des trois (supabase/happy-hour.sql).
        // Sans ce patch, l'appel échoue et l'affichage reste celui d'avant.
        publicClient.rpc("prix_carte", { p_restaurant: restaurantId }),
      ]);

      const rankById = new Map<string, number>();
      if (!ranksRes.error && ranksRes.data)
        for (const r of ranksRes.data as { id: string; offer_rank: number | null }[])
          if (r.offer_rank !== null) rankById.set(r.id, r.offer_rank);

      const promoById = new Map<string, number>();
      if (!promosRes.error && promosRes.data)
        for (const r of promosRes.data as { id: string; promo_price: number | string | null }[]) {
          const v = Number(r.promo_price);
          if (Number.isFinite(v) && v > 0) promoById.set(r.id, v);
        }

      // LE HAPPY HOUR PASSE PAR LE PRIX BARRÉ EXISTANT. Il n'a pas besoin de
      // son propre affichage : une remise horaire se montre exactement comme
      // une offre — prix carte rayé, prix réduit à côté. Écraser `promoById`
      // avec le prix effectif suffit, et garantit que ce qui est AFFICHÉ est
      // ce qui sera FACTURÉ.
      //
      // ⚠️ Le menu est en cache 5 minutes : à la bascule d'une plage, le prix
      // affiché peut retarder d'autant. Le panier, lui, porte le prix relu à
      // l'ajout — le convive voit donc le vrai prix avant d'envoyer.
      if (!prixRes.error && Array.isArray(prixRes.data))
        for (const r of prixRes.data as {
          product_id: string;
          prix_carte: number | string;
          prix_effectif: number | string;
          happy_hour: boolean;
        }[]) {
          if (!r.happy_hour) continue;
          const v = Number(r.prix_effectif);
          if (Number.isFinite(v) && v > 0) promoById.set(r.product_id, v);
        }

      return rows.map((r) => ({
        ...r,
        __offerRank: rankById.get(r.id),
        __promoPrice: promoById.get(r.id),
        __videos: videosById.get(r.id),
        __variants: variantsById.get(r.id),
        __supplements: suppsById
          .get(r.id)
          ?.filter((x) => x && typeof x.name === "string" && x.name.trim())
          .map((x) => ({ name: x.name.trim(), price: Number(x.price) || 0 })),
      }));
    },
    ["menu-products", restaurantId],
    { tags: [menuTag(restaurantId)], revalidate: 300 },
  )();

/**
 * Tous les produits disponibles du restaurant.
 *
 * `cache()` : l'accueil client appelle `getPopularProducts()` ET
 * `getOfferProducts()`, qui reposent tous deux là-dessus — sans dédoublonnage
 * par rendu, la même liste était demandée deux fois.
 */
export const getProducts = cache(async (): Promise<ProductWithMedia[]> => {
  const restaurant = await getRestaurant();
  return (await fetchProducts(restaurant.id)).map((r) => {
    const extras = r as {
      __videos?: string[];
      __variants?: string[];
      __supplements?: { name: string; price: number }[];
      __offerRank?: number;
      __promoPrice?: number;
    };
    const p = toProduct(r);
    // Union vidéo principale + vidéos additionnelles, sans doublon.
    const videos = [...new Set([p.video, ...(extras.__videos ?? [])].filter((v): v is string => !!v))];
    return {
      ...p,
      variants: extras.__variants,
      supplements: extras.__supplements,
      videos: videos.length ? videos : undefined,
      offerRank: extras.__offerRank,
      // Un prix d'offre SUPÉRIEUR au prix normal n'est pas une offre : le
      // back-office l'interdit, mais une écriture SQL directe, elle, ne le
      // sait pas. On l'ignore plutôt que d'afficher une promotion à la hausse.
      promoPrice:
        extras.__promoPrice !== undefined && extras.__promoPrice < p.price
          ? extras.__promoPrice
          : undefined,
    };
  });
});

export async function getProduct(slug: string): Promise<ProductWithMedia | undefined> {
  // Servi depuis le CACHE du menu (fetchProducts, 5 min, invalidé par le
  // back-office) : ouvrir une fiche produit ne coûte plus aucune requête
  // Supabase à froid — c'était trois. Sur une connexion de salle à
  // 250-400 ms l'aller-retour, c'est l'essentiel du temps d'ouverture.
  return (await getProducts()).find((p) => p.slug === slug);
}

/**
 * « Les plus populaires » de l'accueil client, en trois paliers :
 *   1. produits COMMANDÉS au moins une fois, classés par nombre de commandes
 *      (vue agrégée `product_order_counts` — cf. supabase/popular-products.sql) ;
 *   2. restaurant tout neuf, rien de commandé → produits marqués « populaires » ;
 *   3. sinon → les produits du menu tels quels (la section ne reste jamais vide).
 * Lecture défensive : sans le patch SQL, la vue n'existe pas et on passe
 * directement aux paliers 2 et 3.
 */
export async function getPopularProducts(limit = 8): Promise<Product[]> {
  const products = await getProducts();
  if (products.length === 0) return products;

  let counts = new Map<string, number>();
  try {
    const supabase = await createClient();
    const { data, error } = await supabase
      .from("product_order_counts")
      .select("product_id, order_count")
      .in("product_id", products.map((p) => p.id));
    if (!error && data)
      counts = new Map(data.map((r) => [r.product_id as string, Number(r.order_count)]));
  } catch {
    // Vue absente (patch non exécuté) — repli silencieux.
  }

  const ordered = products
    .filter((p) => (counts.get(p.id) ?? 0) > 0)
    .sort((a, b) => (counts.get(b.id) ?? 0) - (counts.get(a.id) ?? 0));
  // `limit` : l'accueil n'en montre que huit, la page « Voir tout » les veut
  // tous. Le classement, lui, est le même — sinon les deux écrans donneraient
  // deux palmarès différents du même menu.
  if (ordered.length > 0) return ordered.slice(0, limit);

  const flagged = products.filter((p) => p.popular);
  if (flagged.length > 0) return flagged.slice(0, limit);

  return products.slice(0, limit);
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
 * back-office (champ `badge`). C'est la source de l'encart de l'accueil et de
 * la page /offres — dynamique et sans rien coder en dur.
 *
 * L'ORDRE est celui réglé par l'owner (flèches de la vue « Offres », colonne
 * `offer_rank`, patch supabase/offres-ordre.sql) : la PREMIÈRE est celle que
 * l'encart de l'accueil met en avant.
 *
 * Deux replis, pour que la liste soit toujours ordonnée de façon sensée :
 *   1. sans rang posé → la promo `featured` passe en tête (offre-a-la-une.sql) ;
 *   2. sans patch du tout → l'ordre du menu, comme avant.
 */
export async function getOfferProducts(): Promise<Product[]> {
  const products = await getProducts();
  const offers = products.filter((p) => p.badge);
  if (offers.length < 2) return offers;

  // Une offre sans rang se range APRÈS celles que l'owner a placées.
  const rank = (p: ProductWithMedia) => p.offerRank ?? Number.MAX_SAFE_INTEGER;
  if (offers.some((p) => p.offerRank !== undefined)) {
    // `sort` est stable : à rang égal, l'ordre du menu est conservé.
    return [...offers].sort((a, b) => rank(a) - rank(b));
  }

  // Repli : aucun rang posé — l'ancienne règle « l'étoilé d'abord ».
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
