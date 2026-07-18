import { createClient, getAuthUser } from "@/lib/supabase/server";
import { getCurrentUser } from "./restaurant";

/**
 * État des jeux de fidélité pour l'utilisateur courant : solde réel + jeux
 * déjà joués aujourd'hui (1 gain/jour/jeu, cf. supabase/games.sql).
 */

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

export interface GamesState {
  balance: number;
  playedToday: GameKey[];
}

export async function getGamesState(): Promise<GamesState> {
  const [user, supabase, authUser] = await Promise.all([
    getCurrentUser(),
    createClient(),
    getAuthUser(),
  ]);

  let playedToday: GameKey[] = [];
  if (authUser) {
    // current_date côté client ISO (YYYY-MM-DD) pour filtrer les parties du jour.
    const today = new Date().toISOString().slice(0, 10);
    const { data } = await supabase
      .from("game_plays")
      .select("game_key")
      .eq("profile_id", authUser.id)
      .eq("played_on", today);
    playedToday = (data ?? []).map((r) => r.game_key as GameKey);
  }

  return { balance: user.points, playedToday };
}
