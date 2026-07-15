import { createClient } from "@/lib/supabase/server";

/**
 * Fil de discussion du client courant avec LE SERVEUR de sa table
 * (tables chat_threads / chat_messages). Le serveur assigné à la table est
 * résolu via la fonction `assigned_server` (SECURITY DEFINER, car le client
 * n'a pas le droit de lire server_restaurant_links). Sans session → fil vide.
 */

const RESTAURANT_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";
const TABLE_LABEL = process.env.NEXT_PUBLIC_TABLE_LABEL ?? "T2";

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
    .eq("slug", RESTAURANT_SLUG)
    .maybeSingle();
  if (!restaurant) return null;

  const { data: table } = await supabase
    .from("tables")
    .select("id")
    .eq("restaurant_id", restaurant.id)
    .eq("label", TABLE_LABEL)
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
  const {
    data: { user },
  } = await supabase.auth.getUser();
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

export async function getThreadMessages(): Promise<ChatThreadData> {
  const supabase = await createClient();

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", RESTAURANT_SLUG)
    .single();
  const restaurantId = (restaurant?.id as string) ?? null;

  const [server, { data: { user } }] = await Promise.all([
    getAssignedServer(),
    supabase.auth.getUser(),
  ]);

  if (!user || !restaurantId) return { threadId: null, server, messages: [] };

  const { data: thread } = await supabase
    .from("chat_threads")
    .select("id")
    .eq("client_id", user.id)
    .eq("restaurant_id", restaurantId)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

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
