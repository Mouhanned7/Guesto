import { createClient, getAuthUser } from "@/lib/supabase/server";
import { scannedRestaurantSlug, scannedTableLabel } from "@/lib/scan-context";

/**
 * Fil de discussion du client courant avec LE SERVEUR de sa table
 * (tables chat_threads / chat_messages). Le serveur assigné à la table est
 * résolu via la fonction `assigned_server` (SECURITY DEFINER, car le client
 * n'a pas le droit de lire server_restaurant_links). Sans session → fil vide.
 */


export interface ChatMessage {
  id: string;
  mine: boolean;
  body: string;
  time: string;
}

export interface AssignedServer {
  id: string;
  name: string;
  avatar: string | null;
}

export interface ChatThreadData {
  threadId: string | null;
  server: AssignedServer | null;
  messages: ChatMessage[];
}

const fmtTime = (iso: string) =>
  new Date(iso).toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });

/** Serveur actif assigné à la table courante (ou null). */
export async function getAssignedServer(): Promise<AssignedServer | null> {
  const supabase = await createClient();

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", (await scannedRestaurantSlug()))
    .maybeSingle();
  if (!restaurant) return null;

  const { data: table } = await supabase
    .from("tables")
    .select("id")
    .eq("restaurant_id", restaurant.id)
    .eq("label", (await scannedTableLabel()))
    .maybeSingle();
  if (!table) return null;

  const { data } = await supabase.rpc("assigned_server", { p_table: table.id });
  if (!data || typeof data !== "object") return null;
  const s = data as { id?: string; name?: string; avatar?: string | null };
  if (!s.id) return null;
  return { id: s.id, name: s.name ?? "Votre serveur", avatar: s.avatar ?? null };
}

/** Nombre de messages non lus (envoyés par le serveur, pas encore lus). */
export async function getUnreadMessageCount(): Promise<number> {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) return 0;

  const { data: threads } = await supabase.from("chat_threads").select("id").eq("client_id", user.id);
  const ids = (threads ?? []).map((t) => t.id as string);
  if (ids.length === 0) return 0;

  const { count } = await supabase
    .from("chat_messages")
    .select("id", { count: "exact", head: true })
    .in("thread_id", ids)
    .neq("sender_id", user.id)
    .is("read_at", null);

  return count ?? 0;
}

/**
 * Fil du client : avec le SERVEUR de sa table par défaut, ou avec la
 * DIRECTION (`audience = "owner"`, ouvert depuis le profil du restaurant).
 *
 * La colonne `audience` n'existe qu'une fois chat-client-owner.sql appliqué :
 * la lecture est défensive — sans le patch, le fil « direction » ressort vide
 * plutôt que de casser la page.
 */
export async function getThreadMessages(
  audience: "server" | "owner" = "server",
): Promise<ChatThreadData> {
  const supabase = await createClient();

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", (await scannedRestaurantSlug()))
    .single();
  const restaurantId = (restaurant?.id as string) ?? null;

  // Le fil DIRECTION n'a pas de serveur : inutile de le résoudre.
  const [server, user] = await Promise.all([
    audience === "owner" ? Promise.resolve(null) : getAssignedServer(),
    getAuthUser(),
  ]);

  if (!user || !restaurantId) return { threadId: null, server, messages: [] };

  let q = supabase
    .from("chat_threads")
    .select("id")
    .eq("client_id", user.id)
    .eq("restaurant_id", restaurantId);
  q = audience === "owner" ? q.eq("audience", "owner") : q.neq("audience", "owner");
  let { data: thread, error: threadError } = await q
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (threadError) {
    // Colonne `audience` absente (patch non joué) : le fil direction n'existe
    // pas encore, et le fil de salle se relit sans le filtre.
    if (audience === "owner") return { threadId: null, server, messages: [] };
    ({ data: thread } = await supabase
      .from("chat_threads")
      .select("id")
      .eq("client_id", user.id)
      .eq("restaurant_id", restaurantId)
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle());
  }

  const threadId = (thread?.id as string) ?? null;
  if (!threadId) return { threadId: null, server, messages: [] };

  const { data: rows } = await supabase
    .from("chat_messages")
    .select("id, sender_id, body, created_at")
    .eq("thread_id", threadId)
    .order("created_at", { ascending: true });

  const messages: ChatMessage[] = (rows ?? []).map((m) => ({
    id: m.id as string,
    mine: m.sender_id === user.id,
    body: m.body as string,
    time: fmtTime(m.created_at as string),
  }));

  return { threadId, server, messages };
}
