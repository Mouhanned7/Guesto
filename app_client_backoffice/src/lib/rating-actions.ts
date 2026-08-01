"use server";

import { updateTag } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { scannedRestaurantSlug } from "@/lib/scan-context";
import { restaurantTag } from "@/data/restaurant";

/**
 * Note de visite : écrit un avis « restaurant » dans la table `ratings`.
 * Avec session (compte ou anonyme) l'avis est rattaché au client ; sans
 * session possible, repli « avis invité » (client_id null — voir
 * supabase/guest-ratings.sql). Plus aucun blocage « Session impossible ».
 */


export type RatingResult = { ok?: boolean; error?: string };

const clamp = (n: number) => Math.max(1, Math.min(5, Math.round(n)));

/**
 * La note de SERVICE du client est enregistrée comme note du SERVEUR de la
 * commande (`target='server'`, lié au `server_id` de la commande) → elle
 * alimente le profil « CV » du serveur (back-office). Best-effort : requiert un
 * client authentifié membre de la commande (RLS) et un serveur assigné ; sinon
 * on n'insère rien et la note restaurant reste valide. Erreurs (doublon, RLS)
 * ignorées pour ne pas bloquer l'envoi de l'avis.
 */
async function recordServerRating(
  supabase: Awaited<ReturnType<typeof createClient>>,
  restaurantId: string,
  user: { id: string } | null,
  orderId: string | null | undefined,
  serviceStars: number,
  comment: string,
): Promise<void> {
  // Étoiles non choisies (0) : ne rien enregistrer — clamp() en ferait un 1★.
  if (serviceStars < 1 || !user || !orderId) return;
  const { data: order } = await supabase
    .from("orders")
    .select("server_id")
    .eq("id", orderId)
    .maybeSingle();
  if (!order?.server_id) return; // pas de serveur assigné → rien à noter
  await supabase.from("ratings").insert({
    restaurant_id: restaurantId,
    client_id: user.id,
    order_id: orderId,
    server_id: order.server_id,
    target: "server",
    rating: clamp(serviceStars),
    comment: comment.trim() || null,
  });
}

export async function submitRating(
  restaurantStars: number,
  serviceStars: number,
  comment: string,
  orderId?: string | null,
  ambianceStars = 0,
): Promise<RatingResult> {
  // Étoiles vides par défaut : refuser un envoi sans note choisie.
  if (restaurantStars < 1) return { error: "Choisissez vos étoiles avant d'envoyer." };
  const supabase = await createClient();

  let {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    // Session anonyme si le projet Supabase l'autorise ; sinon on continue
    // sans session et l'avis part en invité.
    const { data } = await supabase.auth.signInAnonymously();
    user = data?.user ?? null;
  }

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", (await scannedRestaurantSlug()))
    .single();
  if (!restaurant) return { error: `Restaurant « ${(await scannedRestaurantSlug())} » introuvable.` };

  // 1) Note restaurant (target='restaurant').
  const { error } = await supabase.from("ratings").insert({
    restaurant_id: restaurant.id,
    client_id: user?.id ?? null,
    // Un avis invité ne peut pas référencer une commande (RLS).
    order_id: user ? (orderId ?? null) : null,
    target: "restaurant",
    rating: clamp(restaurantStars),
    comment: comment.trim() || null,
  });
  if (error) {
    if (error.code === "23505") return { error: "Vous avez déjà noté cette visite — merci !" };
    if (!user)
      return {
        error:
          "Avis invité non activé — exécutez supabase/guest-ratings.sql dans Supabase " +
          `(détail : ${error.message}).`,
      };
    return { error: `Envoi impossible : ${error.message}` };
  }

  // 2) Note service = note du serveur de la commande.
  await recordServerRating(supabase, restaurant.id, user, orderId, serviceStars, "");

  // 3) Note ambiance — best-effort : ignorée tant que le patch
  //    supabase/ambiance-rating.sql n'a pas ajouté la cible à l'enum.
  if (ambianceStars >= 1) {
    await supabase.from("ratings").insert({
      restaurant_id: restaurant.id,
      client_id: user?.id ?? null,
      order_id: user ? (orderId ?? null) : null,
      target: "ambiance",
      rating: clamp(ambianceStars),
    });
  }

  // La note moyenne/le nb d'avis du résumé restaurant sont en cache Next.
  updateTag(restaurantTag(await scannedRestaurantSlug()));

  return { ok: true };
}

// ---------------------------------------------------------------------------
// Avis complet de visite (restaurant + service + chaque plat), depuis le
// pop-up de la page paiement. Fonctionne aussi sans compte (avis invité).
// ---------------------------------------------------------------------------

export type ProductRatingInput = { slug: string; name: string; stars: number; comment: string };

export type VisitReviewInput = {
  restaurant: { stars: number; comment: string };
  service: { stars: number; comment: string };
  /** Optionnelle — enregistrée si notée (cf. supabase/ambiance-rating.sql). */
  ambiance?: { stars: number; comment: string };
  products: ProductRatingInput[];
  orderId?: string | null;
};

export type VisitReviewResult = { ok?: boolean; error?: string; points?: number };

export async function submitVisitReview(input: VisitReviewInput): Promise<VisitReviewResult> {
  const supabase = await createClient();

  let {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    const { data } = await supabase.auth.signInAnonymously();
    user = data?.user ?? null;
  }

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", (await scannedRestaurantSlug()))
    .single();
  if (!restaurant) return { error: `Restaurant « ${(await scannedRestaurantSlug())} » introuvable.` };

  // Nom d'auteur (snapshot) : le profil si connecté, sinon « Invité ».
  let authorName = "Invité";
  let avatarUrl: string | null = null;
  if (user) {
    const { data: profile } = await supabase
      .from("profiles")
      .select("full_name, avatar_url")
      .eq("id", user.id)
      .maybeSingle();
    authorName = profile?.full_name || user.email || "Client";
    avatarUrl = profile?.avatar_url ?? null;
  }

  // 1) Note restaurant (target='restaurant') — sa propre note, plus de
  //    moyenne. Ignorée si les étoiles n'ont pas été choisies (0) : clamp()
  //    en ferait un 1★ silencieux.
  if (input.restaurant.stars >= 1) {
    const { error: ratingError } = await supabase.from("ratings").insert({
      restaurant_id: restaurant.id,
      client_id: user?.id ?? null,
      order_id: user ? (input.orderId ?? null) : null,
      target: "restaurant",
      rating: clamp(input.restaurant.stars),
      comment: input.restaurant.comment.trim() || null,
    });
    if (ratingError && ratingError.code !== "23505") {
      if (!user)
        return {
          error:
            "Avis invité non activé — exécutez supabase/guest-ratings.sql dans Supabase " +
            `(détail : ${ratingError.message}).`,
        };
      return { error: `Envoi impossible : ${ratingError.message}` };
    }
  }

  // 1bis) Note service = note du serveur de la commande (target='server').
  await recordServerRating(supabase, restaurant.id, user, input.orderId, input.service.stars, input.service.comment);

  // 1ter) Note ambiance — best-effort : ignorée tant que le patch
  //       supabase/ambiance-rating.sql n'a pas ajouté la cible à l'enum.
  if (input.ambiance && input.ambiance.stars >= 1) {
    await supabase.from("ratings").insert({
      restaurant_id: restaurant.id,
      client_id: user?.id ?? null,
      order_id: user ? (input.orderId ?? null) : null,
      target: "ambiance",
      rating: clamp(input.ambiance.stars),
      comment: input.ambiance.comment.trim() || null,
    });
  }

  // 2) Un avis par plat noté (resolution slug → product_id).
  const rated = input.products.filter((p) => p.stars > 0);
  if (rated.length) {
    const { data: prodRows } = await supabase
      .from("products")
      .select("id, slug")
      .eq("restaurant_id", restaurant.id)
      .in(
        "slug",
        rated.map((p) => p.slug),
      );
    const idBySlug = new Map((prodRows ?? []).map((r) => [r.slug as string, r.id as string]));

    const reviewRows = rated
      .map((p) => {
        const productId = idBySlug.get(p.slug);
        if (!productId) return null;
        return {
          product_id: productId,
          client_id: user?.id ?? null,
          author_name: authorName,
          avatar_url: avatarUrl,
          rating: clamp(p.stars),
          comment: p.comment.trim() || null,
        };
      })
      .filter(Boolean);

    if (reviewRows.length) {
      const { error: reviewError } = await supabase
        .from("product_reviews")
        .insert(reviewRows as Record<string, unknown>[]);
      if (reviewError && reviewError.code !== "23505" && !user) {
        return {
          error:
            "Avis produit invité non activé — exécutez supabase/guest-product-reviews.sql " +
            `(détail : ${reviewError.message}).`,
        };
      }
    }
  }

  // 3) Bonus de points (compte réel uniquement) — 0 pour invité/anonyme.
  let points = 0;
  if (input.orderId) {
    const { data } = await supabase.rpc("award_review_points", { p_order: input.orderId });
    points = Number(data) || 0;
  }

  // La note moyenne/le nb d'avis du résumé restaurant sont en cache Next.
  updateTag(restaurantTag(await scannedRestaurantSlug()));

  return { ok: true, points };
}
