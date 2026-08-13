import { createClient } from "@/lib/supabase/server";
import { timeAgo } from "@/lib/format";
import { toWebp } from "./images";

/**
 * Avis clients d'un SERVEUR, pour sa page profil dans l'App Client.
 *
 * `ratings` est en lecture publique (policy « ratings : lecture publique ») :
 * un client anonyme peut donc lire les notes ET leurs commentaires. Le profil
 * de l'auteur, lui, n'est pas lisible par les autres clients (RLS) — l'avis
 * s'affiche alors comme « Client ».
 */

export interface PublicServerReview {
  id: string;
  author: string;
  avatar: string | null;
  rating: number;
  /** Vide si le client n'a laissé qu'une note, sans texte. */
  comment: string;
  ago: string;
}

export interface PublicServerRating {
  avg: number;
  count: number;
  reviews: PublicServerReview[];
}

export async function getServerPublicReviews(serverId: string): Promise<PublicServerRating> {
  const supabase = await createClient();

  const { data } = await supabase
    .from("ratings")
    .select("id, rating, comment, created_at, author:profiles!client_id ( full_name, avatar_url )")
    .eq("target", "server")
    .eq("server_id", serverId)
    .order("created_at", { ascending: false })
    .limit(50);

  type Row = {
    id: string;
    rating: number | string;
    comment: string | null;
    created_at: string;
    author: { full_name: string | null; avatar_url: string | null } | null;
  };
  const rows = (data ?? []) as unknown as Row[];

  const values = rows.map((r) => Number(r.rating)).filter((n) => n > 0);
  return {
    avg: values.length ? values.reduce((s, n) => s + n, 0) / values.length : 0,
    count: values.length,
    reviews: rows.map((r) => ({
      id: r.id,
      author: r.author?.full_name?.trim() || "Client",
      avatar: r.author?.avatar_url ? toWebp(r.author.avatar_url) : null,
      rating: Number(r.rating),
      comment: (r.comment ?? "").trim(),
      ago: timeAgo(r.created_at),
    })),
  };
}
