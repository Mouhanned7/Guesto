"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";

/**
 * Conversion de points en solde. Le montant débité est validé par la RPC
 * `redeem_points` (SECURITY DEFINER) — le client ne peut jamais dépenser
 * plus que son solde réel. Réservé aux comptes connectés.
 */

const RESTAURANT_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";

export type RedeemResult = {
  redeemed?: number;
  value?: number;
  balance?: number;
  error?: string;
};

export async function redeemPoints(points: number): Promise<RedeemResult> {
  const supabase = await createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  // Un invité (non connecté ou session anonyme) n'a pas de solde à convertir.
  if (!user || user.is_anonymous) {
    return { error: "Connectez-vous pour convertir vos points." };
  }

  if (!Number.isInteger(points) || points <= 0) {
    return { error: "Montant invalide." };
  }

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", RESTAURANT_SLUG)
    .maybeSingle();

  const { data, error } = await supabase.rpc("redeem_points", {
    p_points: points,
    p_restaurant: restaurant?.id ?? null,
  });

  if (error) return { error: error.message };

  const result = (data ?? {}) as RedeemResult;
  if (result.error) {
    const msg =
      result.error === "insufficient"
        ? "Solde insuffisant."
        : result.error === "invalid_amount"
          ? "Montant invalide."
          : "Conversion impossible.";
    return { error: msg, balance: result.balance };
  }

  revalidatePath("/points");
  revalidatePath("/profil");
  return { redeemed: result.redeemed, value: result.value, balance: result.balance };
}
