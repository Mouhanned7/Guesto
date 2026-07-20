import { cache } from "react";
import { createClient, getAuthUser } from "@/lib/supabase/server";
import { ASSET, IMG, toWebp } from "./images";

/**
 * Restaurant courant de l'App Client.
 * Le slug vient de l'env (en prod, le QR code fournira restaurant + table
 * dans l'URL) ; la table affichée vient de NEXT_PUBLIC_TABLE_LABEL.
 */
const RESTAURANT_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";
// "T2" → affiché "Table 2" partout dans l'UI.
const TABLE_LABEL = (process.env.NEXT_PUBLIC_TABLE_LABEL ?? "T2").replace(/^T/i, "");

export interface RestaurantInfo {
  id: string;
  slug: string;
  name: string;
  cuisine: string;
  city: string;
  logo: string;
  cover: string;
  table: string;
  mode: string;
  phone: string;
  rating: number;
  reviewCount: number;
  accentColor: string | null;
  /** Thème publié depuis le back-office (restaurants.theme) — repli Canari. */
  themePrimary: string;
  themeSecondary: string;
  themeFont: string;
}

// cache() : une seule requête restaurant par rendu, même si plusieurs
// modules data l'appellent (catégories, produits, page…).
export const getRestaurant = cache(async (): Promise<RestaurantInfo> => {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("restaurant_summary")
    .select("id, slug, name, cuisine, city, phone, logo_url, cover_url, accent_color, theme, avg_rating, review_count")
    .eq("slug", RESTAURANT_SLUG)
    .single();

  if (error || !data) {
    throw new Error(
      `Restaurant "${RESTAURANT_SLUG}" introuvable dans Supabase — vérifiez NEXT_PUBLIC_RESTAURANT_SLUG et le seed. (${error?.message ?? "aucune ligne"})`,
    );
  }

  const theme = (data.theme ?? {}) as { primary?: string; secondary?: string; font?: string };

  return {
    id: data.id,
    slug: data.slug,
    name: data.name,
    cuisine: data.cuisine ?? "",
    city: data.city ?? "",
    logo: toWebp(data.logo_url ?? ASSET.logo),
    cover: toWebp(data.cover_url ?? IMG.hero),
    table: TABLE_LABEL,
    mode: "Sur place",
    phone: data.phone ?? "",
    rating: Number(data.avg_rating) || 0,
    reviewCount: Number(data.review_count) || 0,
    accentColor: data.accent_color,
    themePrimary: theme.primary ?? data.accent_color ?? "#F4682E",
    themeSecondary: theme.secondary ?? "#F8964F",
    themeFont: theme.font ?? "Poppins",
  };
});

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
const CLIENT_AVATAR = "/assets/avatar.svg";

const GUEST: CurrentUser = {
  id: null,
  name: "Invité",
  firstName: "Invité",
  email: "",
  avatar: CLIENT_AVATAR,
  points: 0,
  table: TABLE_LABEL,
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
  if (!user) return GUEST;

  const isAnon = user.is_anonymous === true;

  const [{ data: profile }, { data: balance }] = await Promise.all([
    supabase.from("profiles").select("full_name, avatar_url, email").eq("id", user.id).single(),
    supabase.rpc("points_balance", { p_profile: user.id }),
  ]);

  const chosenName = profile?.full_name?.trim();
  const name = isAnon ? chosenName || "Invité" : chosenName || user.email || "Client";

  return {
    id: user.id,
    name,
    firstName: name.split(" ")[0],
    email: isAnon ? "" : (profile?.email ?? user.email ?? ""),
    avatar: profile?.avatar_url ? toWebp(profile.avatar_url) : CLIENT_AVATAR,
    points: Number(balance) || 0,
    table: TABLE_LABEL,
    isGuest: isAnon,
  };
});
