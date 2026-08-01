"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { scannedRestaurantSlug } from "@/lib/scan-context";

/**
 * Réclamation d'une récompense de jeu. Le montant est décidé par la RPC
 * `claim_game_reward` (SECURITY DEFINER) — le client ne fixe jamais les points.
 * Session anonyme créée au besoin. Un gain par jeu et par jour.
 */


const ANON_DISABLED_MSG =
  "Connexion impossible : activez « Anonymous sign-ins » dans Supabase " +
  "(Dashboard → Authentication → Sign In / Providers).";

export type GameKey =
  | "spin"
  | "quiz"
  | "scratch"
  | "memory"
  | "taquin"
  | "tower"
  | "simon"
  | "anagram"
  | "kidsquiz"
  | "kidsmath"
  | "kidsabc"
  | "tictactoe"
  | "quizbattle"
  | "ludo";

export type ClaimResult = {
  awarded?: number;
  balance?: number;
  already?: boolean;
  error?: string;
};

/** Jeux en préparation : garde serveur — aucune récompense ne peut être
 *  réclamée tant que la section n'est pas lancée, même en appelant l'action
 *  directement. Repasser à `true` au lancement. */
const GAMES_ENABLED = false;

export async function claimGameReward(gameKey: GameKey, score?: number): Promise<ClaimResult> {
  if (!GAMES_ENABLED) return { error: "Les jeux arrivent bientôt !" };
  const supabase = await createClient();

  // Session (anonyme si besoin).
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
    .eq("slug", (await scannedRestaurantSlug()))
    .maybeSingle();

  const { data, error } = await supabase.rpc("claim_game_reward", {
    p_game: gameKey,
    p_restaurant: restaurant?.id ?? null,
    p_score: score ?? null,
  });

  if (error) return { error: error.message };

  const result = (data ?? {}) as ClaimResult & { error?: string };
  if (result.error) return { error: "Récompense indisponible." };

  revalidatePath("/jeux");
  return { awarded: result.awarded, balance: result.balance, already: result.already };
}
