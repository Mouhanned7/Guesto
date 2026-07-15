import { createClient } from "@/lib/supabase/server";
import { ASSET, IMG } from "./images";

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
}

export async function getRestaurant(): Promise<RestaurantInfo> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("restaurant_summary")
    .select("id, slug, name, cuisine, city, phone, logo_url, cover_url, accent_color, avg_rating, review_count")
    .eq("slug", RESTAURANT_SLUG)
    .single();

  if (error || !data) {
    throw new Error(
      `Restaurant "${RESTAURANT_SLUG}" introuvable dans Supabase — vérifiez NEXT_PUBLIC_RESTAURANT_SLUG et le seed. (${error?.message ?? "aucune ligne"})`,
    );
  }

  return {
    id: data.id,
    slug: data.slug,
    name: data.name,
    cuisine: data.cuisine ?? "",
    city: data.city ?? "",
    logo: data.logo_url ?? ASSET.logo,
    cover: data.cover_url ?? IMG.hero,
    table: TABLE_LABEL,
    mode: "Sur place",
    phone: data.phone ?? "",
    rating: Number(data.avg_rating) || 0,
    reviewCount: Number(data.review_count) || 0,
    accentColor: data.accent_color,
  };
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

const GUEST: CurrentUser = {
  id: null,
  name: "Invité",
  firstName: "Invité",
  email: "",
  avatar: IMG.avatarWoman,
  points: 0,
  table: TABLE_LABEL,
  isGuest: true,
};

/**
 * Client connecté (Supabase Auth) + solde de points, ou un profil "Invité"
 * quand personne n'est connecté — commander sans compte reste possible.
 */
export async function getCurrentUser(): Promise<CurrentUser> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return GUEST;

  const [{ data: profile }, { data: balance }] = await Promise.all([
    supabase.from("profiles").select("full_name, avatar_url, email").eq("id", user.id).single(),
    supabase.rpc("points_balance", { p_profile: user.id }),
  ]);

  const name = profile?.full_name ?? user.email ?? "Client";
  return {
    id: user.id,
    name,
    firstName: name.split(" ")[0],
    email: profile?.email ?? user.email ?? "",
    avatar: profile?.avatar_url ?? IMG.avatarWoman,
    points: Number(balance) || 0,
    table: TABLE_LABEL,
    isGuest: false,
  };
}
