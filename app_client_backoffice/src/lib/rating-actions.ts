"use server";

import { createClient } from "@/lib/supabase/server";

/**
 * Note de visite : écrit un avis « restaurant » dans la table `ratings`.
 * Session anonyme créée au besoin. RLS : client_id = auth.uid().
 */

const RESTAURANT_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";

const ANON_DISABLED_MSG =
  "Connexion impossible : activez « Anonymous sign-ins » dans Supabase " +
  "(Dashboard → Authentication → Sign In / Providers).";

export type RatingResult = { ok?: boolean; error?: string };

export async function submitRating(
  stars: number,
  comment: string,
  orderId?: string | null,
): Promise<RatingResult> {
  const rating = Math.max(1, Math.min(5, Math.round(stars)));
  const supabase = await createClient();

  let {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    const { data, error } = await supabase.auth.signInAnonymously();
    if (error || !data.user) {
      return { error: error?.message.includes("disabled") ? ANON_DISABLED_MSG : "Session impossible." };
    }
    user = data.user;
  }

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", RESTAURANT_SLUG)
    .single();
  if (!restaurant) return { error: `Restaurant « ${RESTAURANT_SLUG} » introuvable.` };

  const { error } = await supabase.from("ratings").insert({
    restaurant_id: restaurant.id,
    client_id: user.id,
    order_id: orderId ?? null,
    target: "restaurant",
    rating,
    comment: comment.trim() || null,
  });
  if (error) return { error: error.message };

  return { ok: true };
}
