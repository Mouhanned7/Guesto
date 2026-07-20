import { createClient } from "@/lib/supabase/server";
import { timeAgo } from "@/lib/format";
import { IMG, toWebp } from "./images";

/**
 * Détail « CV » d'un serveur pour le back-office owner : identité, expérience
 * (bio + établissements traversés) et avis clients. Toutes les requêtes passent
 * par le client SSR (RLS) — l'owner ne voit que ce que ses policies autorisent.
 */

export interface ServerEstablishment {
  restaurantName: string;
  /** Libellé français du lien : « Actif », « Invitation », « Terminé »… */
  statusLabel: string;
  /** Période lisible « janv. 2024 → aujourd'hui ». */
  period: string;
  current: boolean;
  tableCount: number;
}

export interface ServerReview {
  author: string;
  avatar: string;
  rating: number;
  comment: string;
  ago: string;
}

export interface ServerProfileData {
  id: string;
  name: string;
  avatar: string;
  /** unique_server_id communiqué aux owners pour l'invitation. */
  code: string;
  verificationLabel: string;
  verificationRaw: string;
  bio: string;
  yearsExperience: number;
  establishments: ServerEstablishment[];
  avgRating: number;
  reviewCount: number;
  reviews: ServerReview[];
}

const VERIFICATION_FR: Record<string, string> = {
  verified: "Vérifié",
  approved: "Vérifié",
  pending: "En attente de vérification",
  rejected: "Vérification refusée",
  unverified: "Non vérifié",
};

const LINK_STATUS_FR: Record<string, string> = {
  active: "Actif",
  pending: "Invitation en attente",
  ended: "Terminé",
  inactive: "Terminé",
  removed: "Retiré",
};

/** « janv. 2024 » à partir d'une date ISO. */
function monthYear(iso: string | null): string {
  if (!iso) return "";
  return new Date(iso).toLocaleDateString("fr-FR", { month: "short", year: "numeric" });
}

/** Période d'un établissement : début → fin (ou « aujourd'hui » si en cours). */
function periodLabel(startedAt: string | null, endedAt: string | null): string {
  const start = monthYear(startedAt);
  if (!start && !endedAt) return "Période non renseignée";
  const end = endedAt ? monthYear(endedAt) : "aujourd'hui";
  return start ? `${start} → ${end}` : `Jusqu'à ${end}`;
}

type ServerRow = {
  id: string;
  unique_server_id: string | null;
  bio: string | null;
  years_experience: number | null;
  verification_status: string | null;
  profiles: { full_name: string | null; avatar_url: string | null } | null;
};

type LinkRow = {
  status: string;
  started_at: string | null;
  ended_at: string | null;
  assigned_tables: string[] | null;
  restaurants: { name: string | null } | null;
};

type RatingRow = {
  rating: number | string;
  comment: string | null;
  created_at: string;
  author: { full_name: string | null; avatar_url: string | null } | null;
};

export async function getServerProfile(serverId: string): Promise<ServerProfileData | null> {
  if (!serverId) return null;
  const supabase = await createClient();

  const [serverRes, linksRes, ratingsRes] = await Promise.all([
    supabase
      .from("servers")
      .select(
        "id, unique_server_id, bio, years_experience, verification_status, profiles ( full_name, avatar_url )",
      )
      .eq("id", serverId)
      .maybeSingle(),
    supabase
      .from("server_restaurant_links")
      .select("status, started_at, ended_at, assigned_tables, restaurants ( name )")
      .eq("server_id", serverId)
      .order("started_at", { ascending: false, nullsFirst: false }),
    supabase
      .from("ratings")
      .select("rating, comment, created_at, author:profiles!client_id ( full_name, avatar_url )")
      .eq("target", "server")
      .eq("server_id", serverId)
      .order("created_at", { ascending: false }),
  ]);

  const server = serverRes.data as unknown as ServerRow | null;
  if (!server) return null;

  const links = (linksRes.data ?? []) as unknown as LinkRow[];
  const establishments: ServerEstablishment[] = links.map((l) => ({
    restaurantName: l.restaurants?.name ?? "Établissement",
    statusLabel: LINK_STATUS_FR[l.status] ?? l.status,
    period: periodLabel(l.started_at, l.ended_at),
    current: l.status === "active" && !l.ended_at,
    tableCount: (l.assigned_tables ?? []).length,
  }));

  const ratings = (ratingsRes.data ?? []) as unknown as RatingRow[];
  const reviews: ServerReview[] = ratings
    .filter((r) => (r.comment ?? "").trim().length > 0)
    .map((r) => ({
      author: r.author?.full_name ?? "Client",
      avatar: toWebp(r.author?.avatar_url ?? IMG.avatarMan),
      rating: Number(r.rating),
      comment: (r.comment ?? "").trim(),
      ago: timeAgo(r.created_at),
    }));

  const allRatings = ratings.map((r) => Number(r.rating)).filter((n) => n > 0);
  const avgRating = allRatings.length
    ? allRatings.reduce((sum, n) => sum + n, 0) / allRatings.length
    : 0;

  const rawVerif = server.verification_status ?? "unverified";
  return {
    id: server.id,
    name: server.profiles?.full_name ?? "Serveur",
    avatar: toWebp(server.profiles?.avatar_url ?? IMG.avatarMan),
    code: server.unique_server_id ?? "—",
    verificationLabel: VERIFICATION_FR[rawVerif] ?? rawVerif,
    verificationRaw: rawVerif,
    bio: (server.bio ?? "").trim(),
    yearsExperience: Number(server.years_experience) || 0,
    establishments,
    avgRating,
    reviewCount: allRatings.length,
    reviews,
  };
}
