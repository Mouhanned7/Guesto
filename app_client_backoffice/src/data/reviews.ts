import type { Review } from "@/lib/types";
import { createClient } from "@/lib/supabase/server";
import { timeAgo } from "@/lib/format";
import { IMG, toWebp } from "./images";

/** Avis clients d'un plat (table `product_reviews`), du plus récent au plus ancien. */
export async function getDishReviews(productId: string): Promise<Review[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("product_reviews")
    .select("id, author_name, avatar_url, rating, comment, created_at")
    .eq("product_id", productId)
    .order("created_at", { ascending: false })
    // La fiche produit n'en affiche que 3 ; « Voir plus » déroule le reste sans
    // second aller-retour. 50 borne le poids de la page sur un plat très noté.
    .limit(50);

  if (error) throw new Error(`Chargement des avis impossible : ${error.message}`);

  return (data ?? []).map((r) => ({
    id: r.id,
    author: r.author_name,
    avatar: toWebp(r.avatar_url ?? IMG.avatarAlt),
    // Les étoiles sont rendues avec "★".repeat(rating) — entier requis.
    rating: Math.round(Number(r.rating)),
    text: r.comment ?? "",
    date: timeAgo(r.created_at),
  }));
}
