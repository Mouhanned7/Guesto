"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";

/**
 * Ajout/retrait d'un plat des favoris.
 * Comme le panier, une session anonyme est créée au besoin (le convive n'a
 * pas forcément de compte). RLS garantit qu'on ne touche qu'à ses favoris.
 */

export type ToggleResult = { favorite?: boolean; error?: string };

const ANON_DISABLED_MSG =
  "Connexion impossible : activez « Anonymous sign-ins » dans Supabase " +
  "(Dashboard → Authentication → Sign In / Providers).";

export async function toggleFavorite(productId: string): Promise<ToggleResult> {
  const supabase = await createClient();

  // Session courante, créée anonymement si besoin.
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

  // Déjà favori ? → on retire. Sinon → on ajoute.
  const { data: existing } = await supabase
    .from("favorites")
    .select("product_id")
    .eq("profile_id", user.id)
    .eq("product_id", productId)
    .maybeSingle();

  if (existing) {
    const { error } = await supabase
      .from("favorites")
      .delete()
      .eq("profile_id", user.id)
      .eq("product_id", productId);
    if (error) return { error: error.message };
    revalidatePath("/favoris");
    return { favorite: false };
  }

  const { error } = await supabase
    .from("favorites")
    .insert({ profile_id: user.id, product_id: productId });
  if (error) return { error: error.message };
  revalidatePath("/favoris");
  return { favorite: true };
}
