import { cache } from "react";
import { unstable_cache } from "next/cache";
import { createClient, getAuthUser } from "@/lib/supabase/server";
import { publicClient } from "@/lib/supabase/public";
import { scannedRestaurantSlug, scannedTableNumber } from "@/lib/scan-context";
import { IMG, letterBadge, toWebp } from "./images";

/**
 * Restaurant courant de l'App Client : celui du QR code scanné (cookies posés
 * par /t/[token]), avec repli sur l'environnement quand l'app est ouverte
 * directement en développement.
 */

export interface RestaurantInfo {
  id: string;
  slug: string;
  name: string;
  cuisine: string;
  city: string;
  logo: string;
  /** Faux si le restaurant n'a pas (encore) de logo : l'app affiche alors son
   *  initiale plutôt que le logo Guesto de repli. */
  hasLogo: boolean;
  cover: string;
  table: string;
  mode: string;
  phone: string;
  rating: number;
  reviewCount: number;
  accentColor: string | null;
  /** Fiche Google du restaurant — proposée au client après le paiement. */
  googleMapsUrl: string | null;
  instagramUrl: string | null;
  facebookUrl: string | null;
  /** Galerie dédiée du profil (back-office → Paramètres → Photos). */
  galleryPhotos: string[];
  /**
   * CARTE SEULE : l'app affiche le menu et rien d'autre — ni panier, ni
   * commande, ni chat. C'est le mode d'un fast-food où l'on commande au
   * comptoir. Réglé par l'équipe Guesto (supabase/carte-seule.sql) ; `false`
   * tant que le patch n'est pas joué, donc le produit complet par défaut.
   */
  menuOnly: boolean;
  /** Thème publié depuis le back-office (restaurants.theme) — repli Canari. */
  themePrimary: string;
  themeSecondary: string;
  themeFont: string;
}

/** Tag d'invalidation du résumé public d'un restaurant (thème, nom, logo,
 *  notes) — révoqué par saveTheme (back-office) et par les avis clients. */
export const restaurantTag = (slug: string) => `restaurant-${slug}`;

// Résumé PUBLIC du restaurant, servi depuis le cache de données Next entre
// deux navigations : sans lui, chaque page refaisait le même aller-retour
// Supabase pour des données quasi immuables (nom, logo, thème). Client anon
// sans cookies (contrainte unstable_cache) — données publiques uniquement.
// Invalidations : tag ci-dessus + repli 5 min (revalidate) pour tout ce qui
// n'a pas de point d'invalidation explicite.
const SUMMARY_COLS =
  "id, slug, name, cuisine, city, phone, logo_url, cover_url, accent_color, theme, avg_rating, review_count";

// Liens publics ajoutés par `supabase/restaurant-social-links.sql`. Tant que ce
// patch n'est pas passé, la colonne n'existe pas et Postgres renvoie 42703 :
// on relit alors sans ces colonnes plutôt que de faire tomber TOUTES les pages
// de l'App Client pour deux liens optionnels.
const SUMMARY_LINKS = "google_maps_url, instagram_url, facebook_url";
// Galerie du profil (patch restaurant-gallery.sql) — repli séparé des liens :
// chaque patch manquant ne prive que de SA colonne.
const SUMMARY_GALLERY = "gallery";

type RestaurantSummaryRow = {
  /** Carte seule (patch carte-seule.sql) — absent tant qu'il n'est pas joué. */
  menu_only?: boolean | null;
  id: string;
  slug: string;
  name: string;
  cuisine: string | null;
  city: string | null;
  phone: string | null;
  logo_url: string | null;
  cover_url: string | null;
  accent_color: string | null;
  theme: unknown;
  avg_rating: number | string | null;
  review_count: number | string | null;
  /** Absents tant que `restaurant-social-links.sql` n'a pas été exécuté. */
  google_maps_url?: string | null;
  instagram_url?: string | null;
  facebook_url?: string | null;
  /** Absente tant que `restaurant-gallery.sql` n'a pas été exécuté. */
  gallery?: string[] | null;
};

const fetchRestaurantSummary = (slug: string) =>
  unstable_cache(
    async (): Promise<RestaurantSummaryRow | null> => {
      const read = (cols: string) =>
        publicClient.from("restaurant_summary").select(cols).eq("slug", slug).maybeSingle();

      // Le mode vient de la TABLE `restaurants`, pas de la vue.
      //
      // `restaurant_summary` est un `select r.*` : PostgreSQL FIGE la liste des
      // colonnes au moment où la vue est créée. Toute colonne ajoutée ensuite
      // lui reste invisible — c'est exactement ce qui s'est passé avec
      // `menu_only` : la colonne existait, le restaurant était bien en carte
      // seule, et l'app continuait d'afficher un panier.
      //
      // Lire la table directement rend l'app indépendante de la fraîcheur de
      // la vue. Une requête de plus, mais dans le MÊME cache que le reste
      // (5 min, révoqué par tag) : elle ne coûte rien à l'usage.
      const [sommaire, mode] = await Promise.all([
        (async () => {
          let { data, error } = await read(
            `${SUMMARY_COLS}, ${SUMMARY_LINKS}, ${SUMMARY_GALLERY}`,
          );
          if (error?.code === "42703")
            ({ data, error } = await read(`${SUMMARY_COLS}, ${SUMMARY_LINKS}`));
          if (error?.code === "42703") ({ data, error } = await read(SUMMARY_COLS));
          if (error) throw new Error(`Chargement du restaurant impossible : ${error.message}`);
          return data;
        })(),
        // Défensive : sans supabase/carte-seule.sql, la colonne n'existe pas
        // et tout le monde reste en commande à table.
        publicClient.from("restaurants").select("menu_only").eq("slug", slug).maybeSingle(),
      ]);

      if (!sommaire) return null;
      return {
        // `as unknown as` : la chaîne `select()` est CONCATÉNÉE, donc plus une
        // littérale — l'inférence de supabase-js décroche et rend
        // `GenericStringError` (piège connu du dépôt, cf. CLAUDE.md).
        ...(sommaire as unknown as RestaurantSummaryRow),
        menu_only: mode.error ? false : ((mode.data?.menu_only as boolean | null) ?? false),
      };
    },
    ["restaurant-summary", slug],
    { tags: [restaurantTag(slug)], revalidate: 300 },
  )();

// cache() : une seule requête restaurant par rendu, même si plusieurs
// modules data l'appellent (catégories, produits, page…).
export const getRestaurant = cache(async (): Promise<RestaurantInfo> => {
  const [slug, tableNumber] = await Promise.all([
    scannedRestaurantSlug(),
    scannedTableNumber(),
  ]);
  const data = await fetchRestaurantSummary(slug);

  if (!data) {
    throw new Error(
      `Restaurant "${slug}" introuvable dans Supabase — vérifiez le QR scanné ou NEXT_PUBLIC_RESTAURANT_SLUG.`,
    );
  }

  const theme = (data.theme ?? {}) as { primary?: string; secondary?: string; font?: string };

  return {
    id: data.id,
    slug: data.slug,
    name: data.name,
    cuisine: data.cuisine ?? "",
    city: data.city ?? "",
    // Sans logo publié : pastille avec l'initiale du restaurant — jamais le
    // logo Guesto dans l'app client.
    logo: data.logo_url ? toWebp(data.logo_url) : letterBadge(data.name, data.accent_color ?? undefined),
    hasLogo: !!data.logo_url,
    cover: toWebp(data.cover_url ?? IMG.hero),
    table: tableNumber,
    mode: "Sur place",
    phone: data.phone ?? "",
    rating: Number(data.avg_rating) || 0,
    reviewCount: Number(data.review_count) || 0,
    accentColor: data.accent_color,
    googleMapsUrl: data.google_maps_url ?? null,
    instagramUrl: data.instagram_url ?? null,
    facebookUrl: data.facebook_url ?? null,
    galleryPhotos: (data.gallery ?? []).map(toWebp),
    menuOnly: data.menu_only === true,
    themePrimary: theme.primary ?? data.accent_color ?? "#F4682E",
    themeSecondary: theme.secondary ?? "#F8964F",
    themeFont: theme.font ?? "Poppins",
  };
});

export interface RestaurantReview {
  rating: number;
  comment: string | null;
  /** Date lisible (« 12 juillet 2026 ») — formatée côté serveur. */
  date: string;
}

/**
 * Avis publics du restaurant (écran profil) : notes « restaurant » laissées
 * après paiement. Les noms des clients ne sont pas exposés (RLS profiles) —
 * l'avis est affiché anonymement, comme sur les étiquettes de note du menu.
 */
export async function getRestaurantReviews(
  restaurantId: string,
  limit = 20,
): Promise<RestaurantReview[]> {
  const { data, error } = await publicClient
    .from("ratings")
    .select("rating, comment, created_at")
    .eq("restaurant_id", restaurantId)
    .eq("target", "restaurant")
    .order("created_at", { ascending: false })
    .limit(limit);
  if (error || !data) return [];

  return (data as { rating: number | string; comment: string | null; created_at: string }[]).map(
    (r) => ({
      rating: Number(r.rating) || 0,
      comment: r.comment,
      date: new Date(r.created_at).toLocaleDateString("fr-FR", {
        day: "numeric",
        month: "long",
        year: "numeric",
      }),
    }),
  );
}

export interface CurrentUser {
  id: string | null;
  name: string;
  firstName: string;
  email: string;
  avatar: string;
  points: number;
  table: string;
  isGuest: boolean;
}

// Photo par défaut de l'App Client (avant que le client n'en choisisse une
// depuis /profil). Utilisée pour les invités et comme repli.
// Générée en data-URL AUX COULEURS DU THÈME du restaurant (silhouette accent
// sur fond teinté 12 %) — un SVG statique dans /public ne peut pas lire les
// variables CSS du thème depuis un <img>.
function defaultAvatar(accent: string): string {
  const svg =
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96">` +
    `<rect width="96" height="96" fill="#fff"/>` +
    `<rect width="96" height="96" fill="${accent}" opacity=".13"/>` +
    `<circle cx="48" cy="38" r="16" fill="${accent}"/>` +
    `<path d="M16 96c0-17.7 14.3-32 32-32s32 14.3 32 32" fill="${accent}"/>` +
    `</svg>`;
  return `data:image/svg+xml;utf8,${encodeURIComponent(svg)}`;
}

/** Avatar par défaut à l'accent du restaurant courant (repli orange Guesto). */
async function themedDefaultAvatar(): Promise<string> {
  const accent = await getRestaurant()
    .then((r) => r.themePrimary)
    .catch(() => null);
  return defaultAvatar(accent ?? "#F4682E");
}

const GUEST: Omit<CurrentUser, "avatar" | "table"> = {
  id: null,
  name: "Invité",
  firstName: "Invité",
  email: "",
  points: 0,
  isGuest: true,
};

/**
 * Client connecté (Supabase Auth) + solde de points, ou un profil "Invité"
 * quand personne n'est connecté — commander sans compte reste possible.
 *
 * Une session ANONYME (« continuer en tant qu'invité ») est traitée comme un
 * invité : nom « Invité » (ou le nom qu'il s'est donné dans /profil), aucun
 * email affiché, isGuest = true. On ne montre jamais un nom/email de compte
 * réel tant que le client n'a pas créé de vrai compte.
 */
export const getCurrentUser = cache(async (): Promise<CurrentUser> => {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) {
    return {
      ...GUEST,
      table: await scannedTableNumber(),
      avatar: await themedDefaultAvatar(),
    };
  }

  const isAnon = user.is_anonymous === true;

  const [{ data: profile }, { data: balance }, tableNumber] = await Promise.all([
    supabase.from("profiles").select("full_name, avatar_url, email").eq("id", user.id).single(),
    supabase.rpc("points_balance", { p_profile: user.id }),
    scannedTableNumber(),
  ]);

  const chosenName = profile?.full_name?.trim();
  const name = isAnon ? chosenName || "Invité" : chosenName || user.email || "Client";

  return {
    id: user.id,
    name,
    firstName: name.split(" ")[0],
    email: isAnon ? "" : (profile?.email ?? user.email ?? ""),
    avatar: profile?.avatar_url ? toWebp(profile.avatar_url) : await themedDefaultAvatar(),
    points: Number(balance) || 0,
    table: tableNumber,
    isGuest: isAnon,
  };
});
