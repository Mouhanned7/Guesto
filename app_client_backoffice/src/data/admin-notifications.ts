import { createClient } from "@/lib/supabase/server";
import { getOwner } from "@/data/admin";

/**
 * Lecture des notifications du propriétaire connecté pour la cloche de la barre
 * du haut (src/components/admin/AdminNotifications.tsx). Scoping RLS : la table
 * `notifications` n'expose que les lignes `profile_id = auth.uid()`.
 *
 * On renvoie aussi la liste légère des tables (id → label + état réservé) : le
 * composant client s'en sert pour libeller les notifications temps réel
 * (« Nouvelle commande — T4 », « Table T4 libérée ») à partir des payloads
 * Realtime, qui ne portent que `table_id` et le nouvel état de la ligne.
 */

export interface AdminNotification {
  id: string;
  kind: string; // order | invitation | tip | rating | system
  title: string;
  body: string;
  isRead: boolean;
  createdAt: string; // ISO — le « il y a … » est recalculé côté client
  href: string | null;
}

export interface NotifTableRef {
  id: string;
  label: string;
  reserved: boolean;
}

export interface NotificationsInit {
  ownerProfileId: string;
  restaurantId: string;
  notifications: AdminNotification[];
  unreadCount: number;
  tables: NotifTableRef[];
}

/** Cible de navigation d'une notification selon son type / son meta. */
export function notificationHref(kind: string, meta: Record<string, unknown> | null): string | null {
  const orderId = meta && typeof meta.order_id === "string" ? meta.order_id : null;
  if (orderId) return `/admin/tables?commande=${orderId}`;
  if (kind === "invitation") return "/admin/serveurs";
  if (kind === "rating") return "/admin";
  return null;
}

export async function getNotificationsInit(): Promise<NotificationsInit> {
  const supabase = await createClient();
  const owner = await getOwner();

  const [notifsRes, tablesRes] = await Promise.all([
    supabase
      .from("notifications")
      .select("id, kind, title, body, meta, is_read, created_at")
      .eq("profile_id", owner.id)
      .order("created_at", { ascending: false })
      .limit(20),
    supabase
      .from("tables")
      .select("id, label, is_reserved")
      .eq("restaurant_id", owner.restaurantId)
      .eq("is_active", true),
  ]);

  type NotifRow = {
    id: string;
    kind: string;
    title: string;
    body: string | null;
    meta: Record<string, unknown> | null;
    is_read: boolean;
    created_at: string;
  };

  const notifications: AdminNotification[] = ((notifsRes.data ?? []) as NotifRow[]).map((n) => ({
    id: n.id,
    kind: n.kind,
    title: n.title,
    body: n.body ?? "",
    isRead: n.is_read,
    createdAt: n.created_at,
    href: notificationHref(n.kind, n.meta),
  }));

  const tables: NotifTableRef[] = (tablesRes.data ?? []).map((t) => ({
    id: t.id,
    label: t.label,
    reserved: !!t.is_reserved,
  }));

  return {
    ownerProfileId: owner.id,
    restaurantId: owner.restaurantId,
    notifications,
    unreadCount: notifications.filter((n) => !n.isRead).length,
    tables,
  };
}
