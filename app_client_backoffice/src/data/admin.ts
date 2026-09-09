import { cache } from "react";
import { REMOTE_TABLE_LABEL } from "@/lib/qr-config";
import { FULL_WORKFLOW, nextManualStep, readyToCash, type OrderWorkflow } from "@/lib/order-workflow";
import { createClient, getAuthUser } from "@/lib/supabase/server";
import { timeAgo, timeOfDay } from "@/lib/format";
import { IMG, toWebp } from "./images";

/**
 * Couche de données du back-office : tout est filtré par le restaurant du
 * propriétaire connecté (RLS + requêtes scoping par restaurant_id).
 */

// ---------------------------------------------------------------------------
// Contexte owner (profil + restaurant)
// ---------------------------------------------------------------------------

export interface OwnerInfo {
  id: string;
  name: string;
  firstName: string;
  role: string;
  avatar: string;
  restaurantId: string;
  restaurantName: string;
  /** Logo du restaurant — apposé sur les QR codes imprimés. */
  restaurantLogo: string;
  /** Couleur principale — c'est le FOND des étiquettes QR imprimées. */
  restaurantColor: string;
}

// cache() : le layout et chaque section du panel appellent getOwner —
// une seule résolution profil+restaurant par rendu.
/**
 * Restaurant du propriétaire connecté — le strict minimum pour ÉCRIRE.
 *
 * `getOwner()` ramène aussi le profil (nom, avatar) et le nom du restaurant :
 * utile pour afficher un en-tête, inutile pour une mise à jour de commande.
 * Or chaque aller-retour Supabase coûte 250 à 400 ms depuis la salle : sur une
 * Server Action, deux requêtes évitées, c'est un demi-tour d'écran de moins
 * entre l'appui et le rafraîchissement.
 *
 * La RLS reste l'arbitre : les policies owner filtrent déjà sur
 * `restaurants.owner_id = auth.uid()`. Cet identifiant sert à cadrer la
 * requête, pas à autoriser quoi que ce soit.
 */
export const getOwnerScope = cache(async (): Promise<{ userId: string; restaurantId: string }> => {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) throw new Error("Aucune session propriétaire.");

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("owner_id", user.id)
    .limit(1)
    .single();
  if (!restaurant) throw new Error("Aucun restaurant associé à ce compte.");

  return { userId: user.id, restaurantId: restaurant.id as string };
});

export const getOwner = cache(async (): Promise<OwnerInfo> => {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) throw new Error("Aucune session propriétaire.");

  const [{ data: profile }, { data: restaurant }] = await Promise.all([
    supabase.from("profiles").select("full_name, avatar_url").eq("id", user.id).single(),
    supabase
      .from("restaurants")
      .select("id, name, logo_url, accent_color, theme")
      .eq("owner_id", user.id)
      .limit(1)
      .single(),
  ]);
  if (!restaurant) throw new Error("Aucun restaurant associé à ce compte.");

  const name = profile?.full_name ?? user.email ?? "Propriétaire";
  return {
    id: user.id,
    name,
    firstName: name.split(" ")[0],
    role: "Propriétaire",
    avatar: toWebp(profile?.avatar_url ?? IMG.avatarMan),
    restaurantId: restaurant.id,
    restaurantName: restaurant.name,
    restaurantLogo: restaurant.logo_url ?? "",
    // Même résolution que getRestaurantTheme : le thème prime sur la colonne
    // historique `accent_color`, repli sur l'orange Guesto.
    restaurantColor:
      (restaurant as { theme?: { primary?: string } | null }).theme?.primary ??
      (restaurant as { accent_color?: string | null }).accent_color ??
      "#F4682E",
  };
});

// ---------------------------------------------------------------------------
// Commandes
// ---------------------------------------------------------------------------

export type OrderStatus =
  | "en attente"
  | "confirmée"
  | "en préparation"
  /** Restaurant SANS étape « Prête » : la préparation est le dernier état de
   *  service. Libellé d'affichage uniquement — en base, le statut reste
   *  `preparing` (cf. supabase/parcours-commande.sql). */
  | "à encaisser"
  | "prête"
  | "payée"
  | "annulée";
export type PaymentStatus = "payée" | "partielle" | "non payée";

const STATUS_FR: Record<string, OrderStatus> = {
  pending_confirmation: "en attente",
  confirmed: "confirmée",
  preparing: "en préparation",
  served: "prête",
  paid: "payée",
  cancelled: "annulée",
};
const PAYMENT_FR: Record<string, PaymentStatus> = {
  paid: "payée",
  partial: "partielle",
  unpaid: "non payée",
};

export interface AdminOrder {
  id: string;
  table: string;
  customer: string;
  number: number;
  ago: string;
  time: string;
  date: string;
  total: number;
  status: OrderStatus;
  server: string;
  serverAvatar: string;
  payment: PaymentStatus;
  hot?: boolean;
}

type OrderRow = {
  id: string;
  order_number: number | null;
  status: string;
  payment_status: string;
  total_amount: number | string;
  created_at: string;
  submitted_at: string | null;
  tables: { label: string } | null;
  servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
  order_participants: { display_name: string; is_guest: boolean }[];
};

/** Filtres de la liste des commandes (valeurs enums côté base). */
export interface OrderFilters {
  status?: string; // pending_confirmation | confirmed | preparing | served | paid | cancelled
  payment?: string; // paid | partial | unpaid
  tableId?: string; // historique d'une table (panneau latéral de /admin/tables)
}

export async function getLiveOrders(limit = 25, filters: OrderFilters = {}): Promise<AdminOrder[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  let query = supabase
    .from("orders")
    .select(
      `id, order_number, status, payment_status, total_amount, created_at, submitted_at,
       tables ( label ),
       servers ( profiles ( full_name, avatar_url ) ),
       order_participants ( display_name, is_guest )`,
    )
    .eq("restaurant_id", owner.restaurantId)
    .neq("status", "selection");
  if (filters.status) query = query.eq("status", filters.status);
  if (filters.payment) query = query.eq("payment_status", filters.payment);
  if (filters.tableId) query = query.eq("table_id", filters.tableId);
  const { data, error } = await query.order("created_at", { ascending: false }).limit(limit);

  if (error) throw new Error(`Chargement des commandes impossible : ${error.message}`);

  return ((data ?? []) as unknown as OrderRow[]).map((o) => {
    const namedDiner = o.order_participants.find((p) => !p.is_guest) ?? o.order_participants[0];
    const submitted = o.submitted_at ?? o.created_at;
    return {
      id: o.id,
      table: o.tables?.label ?? "—",
      customer: namedDiner?.display_name ?? "Invité",
      number: o.order_number ?? 0,
      ago: timeAgo(submitted),
      time: timeOfDay(submitted),
      date: new Date(submitted).toLocaleDateString("fr-FR", { day: "numeric", month: "short" }),
      total: Number(o.total_amount),
      status: STATUS_FR[o.status] ?? "en attente",
      server: o.servers?.profiles?.full_name?.split(" ")[0] ?? "—",
      serverAvatar: toWebp(o.servers?.profiles?.avatar_url ?? IMG.avatarMan),
      payment: PAYMENT_FR[o.payment_status] ?? "non payée",
      hot:
        o.status === "pending_confirmation" &&
        Date.now() - new Date(submitted).getTime() < 5 * 60 * 1000,
    };
  });
}

// ---------------------------------------------------------------------------
// Totaux par serveur (dashboard) — « qui a servi combien », par période
// ---------------------------------------------------------------------------

export interface ServerTotals {
  serverId: string | null;
  name: string;
  avatar: string;
  /** Commandes prises en charge (hors annulées). */
  orders: number;
  /** Encore en cours (confirmée / préparation / prête non payée). */
  inProgress: number;
  cancelled: number;
  /** Somme encaissée (commandes payées). */
  revenue: number;
}

/**
 * Le journal TOTAL de chaque serveur : commandes traitées, en cours, annulées
 * et chiffre encaissé — filtrable par jour précis, période glissante et
 * serveur. Les commandes sans serveur (pas encore confirmées) sont regroupées
 * sous « Non assigné » : les masquer ferait « disparaître » du chiffre.
 */
export async function getServerTotals(filters: {
  serverId?: string;
  day?: string; // AAAA-MM-JJ
  days?: number; // période glissante
} = {}): Promise<ServerTotals[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  let query = supabase
    .from("orders")
    .select(
      "server_id, status, payment_status, total_amount, servers ( profiles ( full_name, avatar_url ) )",
    )
    .eq("restaurant_id", owner.restaurantId)
    // Les paniers en cours n'ont ni serveur ni valeur : rien à compter.
    .neq("status", "selection");
  if (filters.serverId) query = query.eq("server_id", filters.serverId);
  if (filters.day && /^\d{4}-\d{2}-\d{2}$/.test(filters.day)) {
    const start = new Date(`${filters.day}T00:00:00`);
    const end = new Date(start.getTime() + 24 * 3600 * 1000);
    query = query.gte("created_at", start.toISOString()).lt("created_at", end.toISOString());
  } else if (filters.days) {
    query = query.gte("created_at", new Date(Date.now() - filters.days * 24 * 3600 * 1000).toISOString());
  }
  const { data, error } = await query.limit(1000);
  if (error) throw new Error(`Chargement des totaux serveurs impossible : ${error.message}`);

  type Row = {
    server_id: string | null;
    status: string;
    payment_status: string;
    total_amount: number | string;
    servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
  };
  const byServer = new Map<string, ServerTotals>();
  for (const o of (data ?? []) as unknown as Row[]) {
    const key = o.server_id ?? "—";
    let t = byServer.get(key);
    if (!t) {
      t = {
        serverId: o.server_id,
        name: o.servers?.profiles?.full_name ?? "Non assigné",
        avatar: toWebp(o.servers?.profiles?.avatar_url ?? IMG.avatarMan),
        orders: 0,
        inProgress: 0,
        cancelled: 0,
        revenue: 0,
      };
      byServer.set(key, t);
    }
    if (o.status === "cancelled") t.cancelled += 1;
    else {
      t.orders += 1;
      if (o.status === "paid") t.revenue += Number(o.total_amount) || 0;
      else if (o.status !== "pending_confirmation") t.inProgress += 1;
    }
  }
  // Les plus gros chiffres en tête — c'est un classement de service.
  return [...byServer.values()].sort((a, b) => b.revenue - a.revenue || b.orders - a.orders);
}

// ---------------------------------------------------------------------------
// Produits les plus demandés (dashboard) — « ce qui part le plus »
// ---------------------------------------------------------------------------

export interface TopProduct {
  productId: string;
  name: string;
  image: string;
  /** Articles vendus, quantités cumulées. */
  qty: number;
  /** Chiffre généré par ce produit seul. */
  revenue: number;
  /** Commandes DISTINCTES où il apparaît — deux parts sur un même ticket = 1. */
  orders: number;
}

export interface ProductDemand extends TopProduct {
  /** Une barre par jour (ou par heure si un jour précis est demandé). */
  perDay: { label: string; qty: number; h: number; hot: boolean }[];
  /** Qui l'a servi — le même produit ne part pas au même rythme selon la salle. */
  perServer: { name: string; avatar: string; qty: number; pct: number }[];
}

export interface DemandFilters {
  /** Jour précis AAAA-MM-JJ (prime sur `days`). */
  day?: string;
  /** Période glissante en jours. */
  days?: number;
  serverId?: string;
}

type DemandRow = {
  created_at: string;
  server_id: string | null;
  servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
  order_items: {
    product_id: string | null;
    product_name: string;
    qty: number;
    unit_price: number | string;
    image_url: string | null;
  }[];
};

/**
 * Lecture commune aux deux vues : les commandes RÉELLES du restaurant avec
 * leurs lignes. Ni panier en cours ni commande annulée — on mesure ce qui a
 * été demandé, pas ce qui a été effleuré puis abandonné.
 */
async function fetchDemandOrders(filters: DemandFilters): Promise<DemandRow[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  let query = supabase
    .from("orders")
    .select(
      "created_at, server_id, servers ( profiles ( full_name, avatar_url ) ), order_items ( product_id, product_name, qty, unit_price, image_url )",
    )
    .eq("restaurant_id", owner.restaurantId)
    .not("status", "in", "(selection,cancelled)");

  if (filters.serverId) query = query.eq("server_id", filters.serverId);
  if (filters.day && /^\d{4}-\d{2}-\d{2}$/.test(filters.day)) {
    const start = new Date(`${filters.day}T00:00:00`);
    const end = new Date(start.getTime() + 24 * 3600 * 1000);
    query = query.gte("created_at", start.toISOString()).lt("created_at", end.toISOString());
  } else if (filters.days) {
    query = query.gte(
      "created_at",
      new Date(Date.now() - filters.days * 24 * 3600 * 1000).toISOString(),
    );
  }

  const { data, error } = await query.order("created_at", { ascending: true }).limit(1000);
  if (error) throw new Error(`Chargement des produits demandés impossible : ${error.message}`);
  return (data ?? []) as unknown as DemandRow[];
}

/** Classement des produits par quantité vendue. */
export async function getTopProducts(filters: DemandFilters = {}, limit = 8): Promise<TopProduct[]> {
  const rows = await fetchDemandOrders(filters);
  const map = new Map<string, TopProduct>();

  for (const o of rows) {
    // Un produit peut occuper PLUSIEURS lignes d'un même ticket (deux parfums,
    // un ajout après confirmation) : il ne compte qu'une commande.
    const counted = new Set<string>();
    for (const it of o.order_items ?? []) {
      const key = it.product_id ?? it.product_name;
      let t = map.get(key);
      if (!t) {
        t = {
          productId: it.product_id ?? "",
          name: it.product_name,
          image: toWebp(it.image_url ?? IMG.food1),
          qty: 0,
          revenue: 0,
          orders: 0,
        };
        map.set(key, t);
      }
      t.qty += it.qty;
      t.revenue += (Number(it.unit_price) || 0) * it.qty;
      if (!counted.has(key)) {
        t.orders += 1;
        counted.add(key);
      }
    }
  }

  return [...map.values()]
    .sort((a, b) => b.qty - a.qty || b.revenue - a.revenue)
    .slice(0, limit);
}

/** Demande détaillée d'UN produit : courbe, serveurs, totaux. */
export async function getProductDemand(
  productId: string,
  filters: DemandFilters = {},
): Promise<ProductDemand | null> {
  if (!productId) return null;
  const rows = await fetchDemandOrders(filters);

  const single = Boolean(filters.day);
  const buckets = new Map<string, number>();
  const servers = new Map<string, { name: string; avatar: string; qty: number }>();
  let name = "";
  let image: string = IMG.food1;
  let qty = 0;
  let revenue = 0;
  let orders = 0;

  // Sur une période glissante, l'axe est prérempli : un jour sans vente doit
  // se voir comme un creux, pas disparaître du graphique.
  if (!single && filters.days) {
    for (let i = filters.days - 1; i >= 0; i--) {
      const d = new Date(Date.now() - i * 24 * 3600 * 1000);
      buckets.set(d.toDateString(), 0);
    }
  }

  for (const o of rows) {
    const lines = (o.order_items ?? []).filter((it) => it.product_id === productId);
    if (lines.length === 0) continue;
    orders += 1;

    const at = new Date(o.created_at);
    const key = single ? `${at.getHours()}` : at.toDateString();
    let sub = 0;
    for (const it of lines) {
      sub += it.qty;
      revenue += (Number(it.unit_price) || 0) * it.qty;
      if (!name) {
        name = it.product_name;
        image = toWebp(it.image_url ?? IMG.food1);
      }
    }
    qty += sub;
    buckets.set(key, (buckets.get(key) ?? 0) + sub);

    const sName = o.servers?.profiles?.full_name ?? "Non assigné";
    const cur = servers.get(sName) ?? {
      name: sName,
      avatar: toWebp(o.servers?.profiles?.avatar_url ?? IMG.avatarMan),
      qty: 0,
    };
    cur.qty += sub;
    servers.set(sName, cur);
  }

  if (!name) return null;

  const entries = [...buckets.entries()];
  if (single) entries.sort((a, b) => Number(a[0]) - Number(b[0]));
  const max = Math.max(...entries.map(([, v]) => v), 1);
  const perDay = entries.map(([key, v]) => ({
    label: single ? `${key}h` : DAY_LABELS[new Date(key).getDay()],
    qty: v,
    h: Math.max(6, Math.round((v / max) * 150)),
    hot: v > 0 && v === max,
  }));

  const maxServer = Math.max(...[...servers.values()].map((s) => s.qty), 1);
  const perServer = [...servers.values()]
    .sort((a, b) => b.qty - a.qty)
    .map((s) => ({ ...s, pct: Math.round((s.qty / maxServer) * 100) }));

  return { productId, name, image, qty, revenue, orders, perDay, perServer };
}

// ---------------------------------------------------------------------------
// Messagerie CLIENT ↔ DIRECTION (/admin/messages)
// ---------------------------------------------------------------------------

export interface ClientThread {
  id: string;
  /** Le convive n'est PAS nommable : son profil n'est pas lisible par l'owner
   *  (et il commande souvent sans compte). On l'identifie par son fil. */
  label: string;
  lastMessage: string;
  lastAt: string;
  /** Messages du client que la direction n'a pas encore lus. */
  unread: number;
}

export interface ClientChatMessage {
  id: string;
  body: string;
  /** Écrit par la DIRECTION (nous) plutôt que par le client. */
  mine: boolean;
  at: string;
}

/** Fils ouverts par des clients depuis le profil du restaurant. */
export async function getClientThreads(): Promise<ClientThread[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  const { data, error } = await supabase
    .from("chat_threads")
    .select("id, created_at, client_id, chat_messages ( body, sender_id, created_at, read_at )")
    .eq("restaurant_id", owner.restaurantId)
    .eq("audience", "owner")
    .order("created_at", { ascending: false })
    .limit(100);
  // Colonne `audience` absente : le patch chat-client-owner.sql n'est pas joué.
  if (error) return [];

  type Row = {
    id: string;
    created_at: string;
    client_id: string | null;
    chat_messages: { body: string; sender_id: string; created_at: string; read_at: string | null }[];
  };

  return ((data ?? []) as unknown as Row[])
    .map((t) => {
      const msgs = [...(t.chat_messages ?? [])].sort((a, b) => (a.created_at < b.created_at ? -1 : 1));
      const last = msgs[msgs.length - 1];
      return {
        id: t.id,
        label: "Client " + t.id.slice(0, 4).toUpperCase(),
        lastMessage: last?.body ?? "",
        lastAt: last?.created_at ?? t.created_at,
        unread: msgs.filter((m) => m.sender_id === t.client_id && !m.read_at).length,
      };
    })
    // Le fil qui vient de bouger passe en tête : c'est celui qui attend.
    .sort((a, b) => (a.lastAt < b.lastAt ? 1 : -1));
}

/** Messages d'UN fil client, du plus ancien au plus récent. */
export async function getClientThreadMessages(threadId: string): Promise<ClientChatMessage[]> {
  if (!threadId) return [];
  const supabase = await createClient();
  const owner = await getOwner();

  const { data: thread } = await supabase
    .from("chat_threads")
    .select("id, client_id")
    .eq("id", threadId)
    .eq("restaurant_id", owner.restaurantId)
    .maybeSingle();
  if (!thread) return [];

  const { data } = await supabase
    .from("chat_messages")
    .select("id, body, sender_id, created_at")
    .eq("thread_id", threadId)
    .order("created_at", { ascending: true })
    .limit(300);

  const clientId = (thread as { client_id: string | null }).client_id;
  return ((data ?? []) as { id: string; body: string; sender_id: string; created_at: string }[]).map(
    (m) => ({ id: m.id, body: m.body, mine: m.sender_id !== clientId, at: m.created_at }),
  );
}

// ---------------------------------------------------------------------------
// Journal des commandes (/admin/commandes) — par serveur, avec les produits
// ---------------------------------------------------------------------------

export interface JournalOrder {
  id: string;
  number: number;
  table: string;
  tableId: string | null;
  date: string;
  time: string;
  total: number;
  status: string;
  statusRaw: string;
  payment: string;
  /** Commentaire du client, transmis avec la commande (« sans oignons »…). */
  note: string;
  serverId: string | null;
  server: string;
  serverAvatar: string;
  items: { name: string; qty: number; image: string; price: number; note: string }[];
}

/**
 * Toutes les commandes du restaurant (hors paniers en cours), avec leurs
 * produits — filtrables par serveur et par statut. C'est la vue « qui a servi
 * quoi » que le plan de salle, organisé par table, ne montre pas.
 */
export async function getOrdersJournal(filters: {
  serverId?: string;
  status?: string;
  /** Jour précis, au format AAAA-MM-JJ (prime sur `days`). */
  day?: string;
  /** Période glissante en jours (7, 30…). */
  days?: number;
  /** Nombre maximal de lignes (pagination « Afficher plus »). */
  limit?: number;
  /** Restreindre à UNE table. */
  tableId?: string;
} = {}): Promise<JournalOrder[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  let query = supabase
    .from("orders")
    .select(
      `id, order_number, status, payment_status, total_amount, created_at, submitted_at, note,
       table_id, server_id,
       tables ( label ),
       servers ( profiles ( full_name, avatar_url ) ),
       order_items ( product_name, qty, image_url, unit_price, note )`,
    )
    .eq("restaurant_id", owner.restaurantId)
    // `selection`            : panier encore en cours sur le téléphone du client.
    // `pending_confirmation` : envoyée, mais PAS encore validée en salle.
    //
    // Aucune des deux n'a sa place ici : le journal est la vue cuisine/caisse,
    // et rien n'atteint la cuisine avant la validation du serveur. Les afficher
    // laissait croire qu'il y avait quelque chose à préparer.
    .not("status", "in", "(selection,pending_confirmation)");
  if (filters.serverId) query = query.eq("server_id", filters.serverId);
  if (filters.status) query = query.eq("status", filters.status);
  if (filters.tableId) query = query.eq("table_id", filters.tableId);
  if (filters.day && /^\d{4}-\d{2}-\d{2}$/.test(filters.day)) {
    // Bornes du jour en HEURE LOCALE du serveur (celle du restaurant).
    const start = new Date(`${filters.day}T00:00:00`);
    const end = new Date(start.getTime() + 24 * 3600 * 1000);
    query = query.gte("created_at", start.toISOString()).lt("created_at", end.toISOString());
  } else if (filters.days) {
    query = query.gte(
      "created_at",
      new Date(Date.now() - filters.days * 24 * 3600 * 1000).toISOString(),
    );
  }
  const { data, error } = await query
    .order("created_at", { ascending: false })
    .limit(filters.limit ?? 200);

  if (error) throw new Error(`Chargement du journal impossible : ${error.message}`);

  type Row = {
    id: string;
    order_number: number | null;
    status: string;
    payment_status: string;
    total_amount: number | string;
    created_at: string;
    submitted_at: string | null;
    table_id: string | null;
    server_id: string | null;
    note: string | null;
    tables: { label: string } | null;
    servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
    order_items: {
      product_name: string;
      qty: number;
      image_url: string | null;
      unit_price: number | string | null;
      note: string | null;
    }[];
  };

  return ((data ?? []) as unknown as Row[]).map((o) => {
    const at = o.submitted_at ?? o.created_at;
    return {
      id: o.id,
      number: o.order_number ?? 0,
      table: o.tables?.label ?? "—",
      tableId: o.table_id,
      date: new Date(at).toLocaleDateString("fr-FR", { day: "numeric", month: "short" }),
      time: timeOfDay(at),
      total: Number(o.total_amount),
      status: STATUS_FR[o.status] ?? "en attente",
      statusRaw: o.status,
      payment: PAYMENT_FR[o.payment_status] ?? "non payée",
      serverId: o.server_id,
      note: o.note ?? "",
      server: o.servers?.profiles?.full_name ?? "Non assigné",
      serverAvatar: toWebp(o.servers?.profiles?.avatar_url ?? IMG.avatarMan),
      items: o.order_items.map((it) => ({
        name: it.product_name,
        qty: it.qty,
        image: toWebp(it.image_url ?? IMG.food1),
        price: Number(it.unit_price) || 0,
        note: it.note ?? "",
      })),
    };
  });
}

// ---------------------------------------------------------------------------
// Équipe de serveurs
// ---------------------------------------------------------------------------

export interface AdminServer {
  id: string;
  linkId: string;
  name: string;
  code: string;
  rating: number;
  orders: number;
  avatar: string;
  tables: string[];
  assignedTableIds: string[];
  status: "actif" | "invitation envoyée";
  /**
   * Un code de caisse est-il défini ? Un BOOLÉEN, jamais le haché : celui-ci
   * ne doit pas traverser jusqu'au navigateur, et il n'y servirait à rien —
   * bcrypt ne se relit pas.
   */
  hasPin: boolean;
}

type LinkRow = {
  id: string;
  status: string;
  assigned_tables: string[];
  servers: {
    id: string;
    unique_server_id: string;
    profiles: { full_name: string | null; avatar_url: string | null } | null;
  } | null;
};

export async function getAdminServers(): Promise<AdminServer[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  const [linksRes, tablesRes, pinsRes, ratingsRes, ordersRes] = await Promise.all([
    supabase
      .from("server_restaurant_links")
      .select(
        "id, status, assigned_tables, servers ( id, unique_server_id, profiles ( full_name, avatar_url ) )",
      )
      .eq("restaurant_id", owner.restaurantId)
      .in("status", ["active", "pending"]),
    supabase.from("tables").select("id, label").eq("restaurant_id", owner.restaurantId),
    // Lecture DÉFENSIVE, à part : `pin_hash` n'existe que si
    // supabase/caisse-pin.sql a été joué. Dans la requête principale, une
    // colonne absente ferait tomber TOUTE la page Serveurs.
    supabase.from("servers").select("id, pin_hash"),
    supabase
      .from("ratings")
      .select("server_id, rating")
      .eq("restaurant_id", owner.restaurantId)
      .eq("target", "server"),
    supabase
      .from("orders")
      .select("server_id")
      .eq("restaurant_id", owner.restaurantId)
      // Ni paniers en cours, ni annulées : le compteur affiché à côté du
      // serveur doit refléter son travail effectif.
      .not("status", "in", "(selection,cancelled)")
      .not("server_id", "is", null)
      // Borne à 90 jours : cette requête ramenait TOUT l'historique du
      // restaurant (aucune limite) pour un simple compteur — et elle est
      // rejouée à CHAQUE re-rendu de /admin/commandes, donc à chaque clic
      // sur un bouton d'action.
      .gte("created_at", new Date(Date.now() - 90 * 24 * 3600 * 1000).toISOString()),
  ]);

  if (linksRes.error)
    throw new Error(`Chargement de l'équipe impossible : ${linksRes.error.message}`);

  const tableLabel = new Map((tablesRes.data ?? []).map((t) => [t.id, t.label]));

  const avecPin = new Set<string>();
  if (!pinsRes.error)
    for (const r of (pinsRes.data ?? []) as { id: string; pin_hash: string | null }[])
      if (r.pin_hash) avecPin.add(r.id);

  const ratingsByServer = new Map<string, number[]>();
  for (const r of ratingsRes.data ?? []) {
    if (!r.server_id) continue;
    const list = ratingsByServer.get(r.server_id) ?? [];
    list.push(Number(r.rating));
    ratingsByServer.set(r.server_id, list);
  }

  const ordersByServer = new Map<string, number>();
  for (const o of ordersRes.data ?? []) {
    if (!o.server_id) continue;
    ordersByServer.set(o.server_id, (ordersByServer.get(o.server_id) ?? 0) + 1);
  }

  return ((linksRes.data ?? []) as unknown as LinkRow[])
    .filter((l) => l.servers)
    .map((l) => {
      const s = l.servers!;
      const ratings = ratingsByServer.get(s.id) ?? [];
      return {
        id: s.id,
        linkId: l.id,
        hasPin: avecPin.has(s.id),
        name: s.profiles?.full_name ?? "Serveur",
        code: s.unique_server_id,
        rating: ratings.length
          ? ratings.reduce((sum, r) => sum + r, 0) / ratings.length
          : 0,
        orders: ordersByServer.get(s.id) ?? 0,
        avatar: toWebp(s.profiles?.avatar_url ?? IMG.avatarMan),
        tables: l.assigned_tables.map((id) => tableLabel.get(id) ?? "?").sort(),
        assignedTableIds: l.assigned_tables,
        status: l.status === "active" ? ("actif" as const) : ("invitation envoyée" as const),
      };
    });
}

// ---------------------------------------------------------------------------
// Tables (plan de salle)
// ---------------------------------------------------------------------------

export type TableStatus = "free" | "reserved" | "occupied" | "awaiting";
export interface AdminTable {
  id: string;
  label: string;
  status: TableStatus;
  reserved: boolean;
  who?: string;
  info?: string;
  /** Étape de la commande en cours (chip sur la carte) : envoyée / confirmée / préparation / servie·non payée. */
  orderStep?: string;
  qrToken: string;
}

/** Étape lisible de la commande active d'une table. */
const TABLE_STEP: Record<string, string> = {
  pending_confirmation: "Commande envoyée",
  confirmed: "Confirmée",
  preparing: "En préparation",
  served: "Prête · non payée",
};
/** Étape lisible, ajustée au parcours : ce qui reste à faire, pas une étape
 *  que ce restaurant a retirée. */
const tableStep = (status: string, workflow: OrderWorkflow): string | undefined =>
  readyToCash(status, workflow) && status !== "served"
    ? "À encaisser"
    : TABLE_STEP[status];

export async function getAdminTables(): Promise<AdminTable[]> {
  const supabase = await createClient();
  const owner = await getOwner();

  // La vignette de la table dit ce qu'il reste à faire, comme le bouton.
  const workflow = await getOrderWorkflowFor(owner.restaurantId);

  const [tablesRes, ordersRes] = await Promise.all([
    supabase
      .from("tables")
      .select("id, label, qr_token, is_reserved")
      .eq("restaurant_id", owner.restaurantId)
      .eq("is_active", true)
      .order("label"),
    supabase
      .from("orders")
      .select(
        "table_id, order_number, status, total_amount, guest_count, order_participants ( display_name, is_guest )",
      )
      .eq("restaurant_id", owner.restaurantId)
      .in("status", ["pending_confirmation", "confirmed", "preparing", "served"]),
  ]);

  if (tablesRes.error)
    throw new Error(`Chargement des tables impossible : ${tablesRes.error.message}`);

  type ActiveOrder = {
    table_id: string;
    order_number: number | null;
    status: string;
    total_amount: number | string;
    guest_count: number;
    order_participants: { display_name: string; is_guest: boolean }[];
  };
  const byTable = new Map<string, ActiveOrder>();
  for (const o of (ordersRes.data ?? []) as unknown as ActiveOrder[]) byTable.set(o.table_id, o);

  return (tablesRes.data ?? []).map((t) => {
    const order = byTable.get(t.id);
    const reserved = !!t.is_reserved;
    if (!order)
      return {
        id: t.id,
        label: t.label,
        status: reserved ? ("reserved" as const) : ("free" as const),
        reserved,
        qrToken: t.qr_token,
      };
    const diner = order.order_participants.find((p) => !p.is_guest) ?? order.order_participants[0];
    const total = Number(order.total_amount);
    return {
      id: t.id,
      label: t.label,
      status: order.status === "served" ? ("awaiting" as const) : ("occupied" as const),
      reserved,
      who: diner?.display_name ?? "Invité",
      info:
        order.status === "served"
          ? `${total.toLocaleString("fr-FR")} DT · à encaisser`
          : `${total.toLocaleString("fr-FR")} DT · #${order.order_number ?? "—"}`,
      orderStep: tableStep(order.status, workflow),
      qrToken: t.qr_token,
    };
  });
}

// ---------------------------------------------------------------------------
// Dashboard (KPIs, ventes 7 jours, commandes par serveur, paiements)
// ---------------------------------------------------------------------------

export interface DashboardStats {
  caToday: number;
  ordersToday: number;
  inProgress: number;
  avgRating: number;
  reviewCount: number;
  topProduct: { name: string; sold: number; image: string } | null;
  salesWeek: { day: string; total: number; h: number; hot?: boolean }[];
  perServer: { name: string; orders: number; pct: number; avatar: string; warn: boolean }[];
  paymentSplit: { paid: number; partial: number; unpaid: number; total: number };
  avgBasket: number;
  avgServiceMin: number | null;
  pointsToday: number;
  liveOrders: AdminOrder[];
  /** Durée moyenne de chaque étape du cycle de vie, sur la fenêtre choisie. */
  stageTimings: StageTiming[];
}

export interface StageTiming {
  /** Ex. « Envoyée → Confirmée ». */
  label: string;
  /** Ce que l'étape mesure concrètement, pour l'owner. */
  hint: string;
  /** Moyenne en minutes, ou null si aucune commande n'a franchi l'étape. */
  avgMin: number | null;
  /** Nombre de commandes ayant réellement franchi l'étape (fiabilité). */
  sample: number;
}

const DAY_LABELS = ["Dim", "Lun", "Mar", "Mer", "Jeu", "Ven", "Sam"];

export async function getDashboardStats(days: 7 | 30 = 7): Promise<DashboardStats> {
  const supabase = await createClient();
  const owner = await getOwner();

  const startOfToday = new Date();
  startOfToday.setHours(0, 0, 0, 0);
  const weekAgo = new Date(startOfToday.getTime() - (days - 1) * 24 * 3600 * 1000);

  type StatOrder = {
    status: string;
    payment_status: string;
    total_amount: number | string;
    created_at: string;
    submitted_at: string | null;
    confirmed_at: string | null;
    preparing_at: string | null;
    served_at: string | null;
    paid_at: string | null;
    servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
    order_items: { product_name: string; qty: number; image_url: string | null }[];
  };

  const [ordersRes, summaryRes, pointsRes, live] = await Promise.all([
    supabase
      .from("orders")
      .select(
        `status, payment_status, total_amount, created_at,
         submitted_at, confirmed_at, preparing_at, served_at, paid_at,
         servers ( profiles ( full_name, avatar_url ) ),
         order_items ( product_name, qty, image_url )`,
      )
      .eq("restaurant_id", owner.restaurantId)
      .neq("status", "selection")
      .gte("created_at", weekAgo.toISOString()),
    supabase
      .from("restaurant_summary")
      .select("avg_rating, review_count")
      .eq("id", owner.restaurantId)
      .single(),
    supabase
      .from("points_transactions")
      .select("points")
      .eq("restaurant_id", owner.restaurantId)
      .gt("points", 0)
      .gte("created_at", startOfToday.toISOString()),
    getLiveOrders(5),
  ]);

  if (ordersRes.error)
    throw new Error(`Chargement du dashboard impossible : ${ordersRes.error.message}`);

  const orders = (ordersRes.data ?? []) as unknown as StatOrder[];
  const today = orders.filter((o) => new Date(o.created_at) >= startOfToday);
  // RÈGLE MÉTIER : une commande ANNULÉE ne compte dans AUCUN total — ni en
  // argent, ni en nombre. `served → cancelled` est autorisé en base
  // (order-cancellation.sql), et une commande prépayée en points garde
  // payment_status='paid' après annulation : sans ces bases expurgées, elle
  // remonterait dans la répartition des paiements et les compteurs du jour.
  const liveWindow = orders.filter((o) => o.status !== "cancelled");
  const todayLive = today.filter((o) => o.status !== "cancelled");

  // KPIs du jour
  const paidToday = today.filter((o) => o.status === "paid");
  const caToday = paidToday.reduce((s, o) => s + Number(o.total_amount), 0);
  const inProgress = today.filter((o) =>
    ["pending_confirmation", "confirmed", "preparing", "served"].includes(o.status),
  ).length;

  // Top produit (7 jours) — un plat d'une commande annulée n'a pas été vendu.
  const soldByProduct = new Map<string, { sold: number; image: string }>();
  for (const o of liveWindow)
    for (const item of o.order_items) {
      const cur = soldByProduct.get(item.product_name) ?? { sold: 0, image: toWebp(item.image_url ?? IMG.food1) };
      cur.sold += item.qty;
      soldByProduct.set(item.product_name, cur);
    }
  const top = [...soldByProduct.entries()].sort((a, b) => b[1].sold - a[1].sold)[0];

  // Ventes par jour (fenêtre 7 ou 30 jours, barres normalisées à 180px)
  const totals = new Map<string, number>();
  for (let i = 0; i < days; i++) {
    const d = new Date(weekAgo.getTime() + i * 24 * 3600 * 1000);
    totals.set(d.toDateString(), 0);
  }
  for (const o of orders) {
    if (o.status !== "paid") continue;
    const key = new Date(o.created_at).toDateString();
    if (totals.has(key)) totals.set(key, (totals.get(key) ?? 0) + Number(o.total_amount));
  }
  const max = Math.max(...totals.values(), 1);
  const sorted = [...totals.values()].sort((a, b) => b - a);
  const hotThreshold = sorted[1] ?? sorted[0];
  const salesWeek = [...totals.entries()].map(([key, total]) => {
    const d = new Date(key);
    return {
      day: days === 7 ? DAY_LABELS[d.getDay()] : String(d.getDate()),
      total,
      h: Math.max(14, Math.round((total / max) * 180)),
      hot: total > 0 && total >= hotThreshold,
    };
  });

  // Commandes du jour par serveur (annulées exclues — même règle que la
  // section « Totaux par serveur » : deux chiffres différents sur le même
  // écran pour le même serveur, c'est un bug).
  const byServer = new Map<string, { orders: number; avatar: string }>();
  for (const o of todayLive) {
    const name = o.servers?.profiles?.full_name;
    if (!name) continue;
    const cur = byServer.get(name) ?? {
      orders: 0,
      avatar: toWebp(o.servers?.profiles?.avatar_url ?? IMG.avatarMan),
    };
    cur.orders += 1;
    byServer.set(name, cur);
  }
  const maxOrders = Math.max(...[...byServer.values()].map((s) => s.orders), 1);
  const perServer = [...byServer.entries()]
    .sort((a, b) => b[1].orders - a[1].orders)
    .map(([name, s]) => ({
      name: name.split(" ")[0],
      orders: s.orders,
      pct: Math.round((s.orders / maxOrders) * 100),
      avatar: s.avatar,
      warn: s.orders / maxOrders < 0.5,
    }));

  // Répartition des paiements (jour) — sur la base expurgée : une commande
  // annulée après prépaiement gonflait « encaissées » et contredisait le CA.
  const paymentSplit = {
    paid: todayLive.filter((o) => o.payment_status === "paid").length,
    partial: todayLive.filter((o) => o.payment_status === "partial").length,
    unpaid: todayLive.filter((o) => o.payment_status === "unpaid").length,
    total: todayLive.length,
  };

  // Temps de service moyen (confirmée → servie) — une commande servie puis
  // annulée (parcours légal) ne doit pas entrer dans la moyenne.
  const served = liveWindow.filter((o) => o.confirmed_at && o.served_at);
  const avgServiceMin = served.length
    ? Math.round(
        served.reduce(
          (s, o) =>
            s + (new Date(o.served_at!).getTime() - new Date(o.confirmed_at!).getTime()) / 60000,
          0,
        ) / served.length,
      )
    : null;

  // ---- Durée moyenne de chaque étape ---------------------------------------
  // Même découpage que la chronologie du détail d'une commande, mais moyenné :
  // l'owner voit d'un coup d'œil OÙ le service perd du temps (attente d'un
  // serveur en salle ? cuisine ? encaissement ?).
  //
  // Une étape n'est comptée que si SES DEUX horodatages existent : une commande
  // encore en préparation ne doit pas tirer la moyenne « Servie » vers le bas.
  // Les commandes annulées sont exclues — leurs étapes sont tronquées.
  const timed = liveWindow;
  const avgBetween = (from: keyof StatOrder, to: keyof StatOrder) => {
    const spans = timed
      .filter((o) => o[from] && o[to])
      .map((o) => (new Date(o[to] as string).getTime() - new Date(o[from] as string).getTime()) / 60000)
      // Une horloge client décalée peut produire un écart négatif : on l'écarte
      // plutôt que de laisser une moyenne négative s'afficher.
      .filter((m) => m >= 0);
    return {
      avgMin: spans.length ? Math.round((spans.reduce((s, m) => s + m, 0) / spans.length) * 10) / 10 : null,
      sample: spans.length,
    };
  };

  const stageTimings: StageTiming[] = [
    { label: "Envoyée → Confirmée", hint: "Le serveur rejoint la table", ...avgBetween("submitted_at", "confirmed_at") },
    { label: "Confirmée → En préparation", hint: "Passage en cuisine", ...avgBetween("confirmed_at", "preparing_at") },
    { label: "En préparation → Prête", hint: "Temps de préparation", ...avgBetween("preparing_at", "served_at") },
    { label: "Prête → Payée", hint: "Encaissement", ...avgBetween("served_at", "paid_at") },
    { label: "Envoyée → Payée", hint: "Durée totale du service", ...avgBetween("submitted_at", "paid_at") },
  ];

  return {
    caToday,
    ordersToday: todayLive.length,
    inProgress,
    avgRating: Number(summaryRes.data?.avg_rating) || 0,
    reviewCount: Number(summaryRes.data?.review_count) || 0,
    topProduct: top ? { name: top[0], sold: top[1].sold, image: top[1].image } : null,
    salesWeek,
    perServer,
    paymentSplit,
    avgBasket: paidToday.length ? caToday / paidToday.length : 0,
    avgServiceMin,
    pointsToday: (pointsRes.data ?? []).reduce((s, p) => s + p.points, 0),
    liveOrders: live,
    stageTimings,
  };
}

// ---------------------------------------------------------------------------
// Avis clients (restaurant, service/serveur, produits)
// ---------------------------------------------------------------------------

export type ReviewKind = "restaurant" | "service" | "produit";

export interface AdminReview {
  id: string;
  kind: ReviewKind;
  /** Serveur ou produit noté. Vide pour un avis sur le restaurant lui-même. */
  subject: string;
  author: string;
  avatar: string;
  rating: number;
  comment: string;
  date: string;
  ago: string;
  /** ISO — sert au tri, jamais affiché. */
  at: string;
}

export interface AdminReviews {
  reviews: AdminReview[];
  /** Moyenne et volume par famille, calculés sur TOUT ce qui a été chargé. */
  stats: Record<ReviewKind | "all", { count: number; avg: number }>;
}

/** Plafond de chargement — une page ne doit pas fondre sous 10 000 avis. */
const REVIEWS_CAP = 300;

/**
 * TOUS les avis reçus par le restaurant, toutes familles confondues.
 *
 * Deux tables distinctes, réunies ici :
 *   • `ratings`         → note du RESTAURANT et note du SERVICE (le serveur) ;
 *   • `product_reviews` → note d'un PLAT.
 *
 * L'auteur d'un `ratings` ne peut PAS être lu dans `profiles` : la RLS réserve
 * les profils clients à eux-mêmes. On passe donc par le convive de la commande
 * (`order_participants`), que le personnel a le droit de lire — c'est aussi ce
 * qui garantit qu'un client sans compte reste « client_anonyme ».
 */
export async function getAdminReviews(): Promise<AdminReviews> {
  const supabase = await createClient();
  const owner = await getOwner();

  const [ratingsRes, productRes] = await Promise.all([
    supabase
      .from("ratings")
      .select(
        `id, target, rating, comment, created_at,
         servers ( profiles ( full_name, avatar_url ) ),
         orders ( order_participants ( display_name, is_guest ) )`,
      )
      .eq("restaurant_id", owner.restaurantId)
      .order("created_at", { ascending: false })
      .limit(REVIEWS_CAP),
    // `products!inner` : sans le INNER, le filtre sur le restaurant ne
    // s'appliquerait pas et on remonterait les avis de TOUS les restaurants.
    supabase
      .from("product_reviews")
      .select(
        "id, author_name, avatar_url, rating, comment, created_at, products!inner ( name, restaurant_id )",
      )
      .eq("products.restaurant_id", owner.restaurantId)
      .order("created_at", { ascending: false })
      .limit(REVIEWS_CAP),
  ]);

  if (ratingsRes.error)
    throw new Error(`Chargement des avis impossible : ${ratingsRes.error.message}`);

  type RatingRow = {
    id: string;
    target: string;
    rating: number | string;
    comment: string | null;
    created_at: string;
    servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
    orders: { order_participants: { display_name: string; is_guest: boolean }[] } | null;
  };
  type ProductReviewRow = {
    id: string;
    author_name: string;
    avatar_url: string | null;
    rating: number | string;
    comment: string | null;
    created_at: string;
    products: { name: string } | null;
  };

  const fmtDate = (iso: string) =>
    new Date(iso).toLocaleDateString("fr-FR", { day: "numeric", month: "short", year: "numeric" });

  const fromRatings: AdminReview[] = ((ratingsRes.data ?? []) as unknown as RatingRow[]).map((r) => {
    const participants = r.orders?.order_participants ?? [];
    // Un convive identifié prime sur un anonyme : c'est l'info utile.
    const diner = participants.find((p) => !p.is_guest) ?? participants[0];
    return {
      id: `r-${r.id}`,
      kind: r.target === "server" ? "service" : "restaurant",
      subject: r.target === "server" ? (r.servers?.profiles?.full_name ?? "Serveur") : "",
      author: diner?.display_name ?? "client_anonyme",
      avatar: toWebp(r.servers?.profiles?.avatar_url ?? IMG.avatarMan),
      rating: Number(r.rating) || 0,
      comment: r.comment?.trim() ?? "",
      date: fmtDate(r.created_at),
      ago: timeAgo(r.created_at),
      at: r.created_at,
    };
  });

  // Un échec ici (table absente, jointure refusée) ne doit pas priver l'owner
  // de ses avis restaurant et service — mais il ne doit pas être SILENCIEUX
  // non plus : sans cette trace, une section vide passerait pour « aucun avis ».
  if (productRes.error) {
    console.error("[admin] avis produits non chargés :", productRes.error);
  }

  const fromProducts: AdminReview[] = ((productRes.data ?? []) as unknown as ProductReviewRow[]).map(
    (p) => ({
      id: `p-${p.id}`,
      kind: "produit" as const,
      subject: p.products?.name ?? "Produit",
      author: p.author_name?.trim() || "client_anonyme",
      avatar: toWebp(p.avatar_url ?? IMG.avatarAlt),
      rating: Number(p.rating) || 0,
      comment: p.comment?.trim() ?? "",
      date: fmtDate(p.created_at),
      ago: timeAgo(p.created_at),
      at: p.created_at,
    }),
  );

  const reviews = [...fromRatings, ...fromProducts].sort((a, b) => b.at.localeCompare(a.at));

  const stats = { all: { count: 0, avg: 0 } } as AdminReviews["stats"];
  for (const kind of ["restaurant", "service", "produit"] as const) {
    const list = reviews.filter((r) => r.kind === kind);
    stats[kind] = {
      count: list.length,
      avg: list.length ? list.reduce((s, r) => s + r.rating, 0) / list.length : 0,
    };
  }
  stats.all = {
    count: reviews.length,
    avg: reviews.length ? reviews.reduce((s, r) => s + r.rating, 0) / reviews.length : 0,
  };

  return { reviews, stats };
}

// ---------------------------------------------------------------------------
// Menu (CRUD côté owner — inclut les produits indisponibles)
// ---------------------------------------------------------------------------

export interface AdminCategory {
  id: string;
  name: string;
  emoji: string;
  imageUrl: string;
  count: number;
  /** Rang d'affichage dans l'app client — réordonnable depuis le back-office. */
  sortOrder: number;
  /** Visible dans l'app client. Une catégorie inactive disparaît du menu du
   *  convive AVEC ses produits, sans rien supprimer ni toucher à chaque fiche. */
  active: boolean;
}

export interface AdminProduct {
  /**
   * Taux de TVA propre au produit (supabase/tva.sql).
   * `null` = il suit celui du restaurant — c'est le cas le plus fréquent.
   */
  tvaTaux?: number | null;
  id: string;
  slug: string;
  name: string;
  price: number;
  /** Prix promotionnel (null = pas d'offre) → section « Offres ». */
  promoPrice: number | null;
  image: string;
  imageUrl: string; // couverture — URL brute (formulaire d'édition)
  /** Photos additionnelles (URLs brutes) → gallery[]. */
  gallery: string[];
  available: boolean;
  categoryId: string | null;
  tagline: string;
  description: string;
  /** Vidéo principale (legacy, = videos[0]). */
  videoUrl: string;
  /** Toutes les vidéos (URLs brutes) → videos[]. Vide si le patch product-media.sql n'est pas appliqué. */
  videos: string[];
  ingredients: string[];
  /** Types au choix (product-variants.sql) — absent si patch non joué. */
  variants?: string[];
  /** Suppléments [{name, price}] (product-supplements.sql). */
  supplements?: { name: string; price: number }[];
  /** Badge promo (ex. « -30% », « Nouveau ») → alimente l'offre « À la une ». */
  badge: string;
  /** Promo « À la une » PAR DÉFAUT de l'app client (une seule par restaurant).
   *  false partout tant que le patch supabase/offre-a-la-une.sql n'est pas appliqué. */
  featured: boolean;
  /** Rang de l'offre chez le client — 0 = celle de l'accueil. null = non rangée
   *  (ou patch supabase/offres-ordre.sql pas encore joué). */
  offerRank: number | null;
}

/**
 * Jeton QR de la table « En ligne » du restaurant, ou `null` si elle n'existe
 * pas encore.
 *
 * C'est lui qui porte les liens partageables — menu sans table, et fiche d'un
 * plat. Requête LÉGÈRE et à part : `getAdminTables()` ramènerait tout le plan
 * de salle et ses commandes pour une seule colonne.
 *
 * `getOwner()` plutôt que `getOwnerScope()` : la page Menu l'a déjà résolu, et
 * il est mémoïsé par rendu — cette lecture ne coûte donc qu'un aller-retour.
 */
export const getRemoteTableToken = cache(async (): Promise<string | null> => {
  const supabase = await createClient();
  const owner = await getOwner();
  const { data } = await supabase
    .from("tables")
    .select("qr_token")
    .eq("restaurant_id", owner.restaurantId)
    .eq("label", REMOTE_TABLE_LABEL)
    .maybeSingle();
  return (data?.qr_token as string | undefined) ?? null;
});

export async function getAdminMenu(): Promise<{
  categories: AdminCategory[];
  products: AdminProduct[];
}> {
  const supabase = await createClient();
  const owner = await getOwner();

  // LES SEPT LECTURES PARTENT ENSEMBLE.
  //
  // Elles étaient enchaînées : chacune attendait la précédente. À 120-200 ms
  // l'aller-retour Supabase, la page Menu payait ~1,3 s d'attente pure là où
  // 0,3 s suffisent — mesuré sur ce projet (518 produits, 83 catégories).
  // Aucune ne dépend d'une autre : rien ne justifiait la file d'attente.
  //
  // Les cinq dernières sont DÉFENSIVES : chaque colonne vient d'un patch SQL
  // qui peut ne pas avoir été joué (product-media, product-variants,
  // product-supplements, offres-ordre, offre-a-la-une). Une colonne absente
  // renvoie une erreur PostgREST, jamais une exception — on lit `error` et on
  // continue sans elle. `Promise.all` est donc sûr ici : aucune de ces
  // promesses ne rejette, elle ne pourrait pas emporter les autres.
  const [catsRes, prodsRes, vidsRes, varsRes, supsRes, ranksRes, featRes, tvaRes] = await Promise.all([
    supabase
      .from("categories")
      .select("id, name, emoji, image_url, sort_order, is_active")
      .eq("restaurant_id", owner.restaurantId)
      .order("sort_order"),
    supabase
      .from("products")
      .select(
        "id, slug, name, price, promo_price, image_url, gallery, is_available, category_id, sort_order, tagline, description, video_url, ingredients, badge",
      )
      .eq("restaurant_id", owner.restaurantId)
      .order("sort_order"),
    // `videos` — supabase/product-media.sql
    supabase.from("products").select("id, videos").eq("restaurant_id", owner.restaurantId),
    // `variants` — supabase/product-variants.sql
    supabase
      .from("products")
      .select("id, variants")
      .eq("restaurant_id", owner.restaurantId)
      .not("variants", "is", null),
    // `supplements` — supabase/product-supplements.sql
    supabase
      .from("products")
      .select("id, supplements")
      .eq("restaurant_id", owner.restaurantId)
      .not("supplements", "is", null),
    // `offer_rank` — supabase/offres-ordre.sql (ordre des offres)
    supabase
      .from("products")
      .select("id, offer_rank")
      .eq("restaurant_id", owner.restaurantId)
      .not("offer_rank", "is", null),
    // `featured` — supabase/offre-a-la-une.sql (la promo de l'accueil)
    supabase
      .from("products")
      .select("id")
      .eq("restaurant_id", owner.restaurantId)
      .eq("featured", true)
      .limit(1)
      .maybeSingle(),
    // `tva_taux` — supabase/tva.sql. NULL sur un produit = taux du restaurant,
    // d'où la lecture SANS filtre : on doit distinguer « pas de taux propre »
    // de « colonne absente ».
    supabase.from("products").select("id, tva_taux").eq("restaurant_id", owner.restaurantId),
  ]);

  // Le menu lui-même, en revanche, ne se dégrade pas : sans catégories ni
  // produits il n'y a rien à afficher, autant le dire.
  if (catsRes.error || prodsRes.error)
    throw new Error(
      `Chargement du menu impossible : ${(catsRes.error ?? prodsRes.error)!.message}`,
    );

  const videosById = new Map<string, string[]>();
  if (!vidsRes.error && vidsRes.data)
    for (const v of vidsRes.data as { id: string; videos: string[] | null }[])
      if (Array.isArray(v.videos)) videosById.set(v.id, v.videos);

  const variantsById = new Map<string, string[]>();
  if (!varsRes.error && varsRes.data)
    for (const v of varsRes.data as { id: string; variants: string[] | null }[])
      if (v.variants?.length) variantsById.set(v.id, v.variants);

  const suppsById = new Map<string, { name: string; price: number }[]>();
  if (!supsRes.error && supsRes.data)
    for (const r of supsRes.data as {
      id: string;
      supplements: { name: string; price: number }[] | null;
    }[])
      if (r.supplements?.length) suppsById.set(r.id, r.supplements);

  const rankById = new Map<string, number>();
  if (!ranksRes.error && ranksRes.data)
    for (const r of ranksRes.data as { id: string; offer_rank: number | null }[])
      if (r.offer_rank !== null) rankById.set(r.id, r.offer_rank);

  const featuredId: string | null =
    !featRes.error && featRes.data ? ((featRes.data as { id: string }).id ?? null) : null;

  // Taux de TVA propres aux produits. Colonne absente (patch tva.sql non joué)
  // → table vide, et chaque produit hérite du taux du restaurant à l'affichage.
  const tvaById = new Map<string, number>();
  if (!tvaRes.error && tvaRes.data)
    for (const r of tvaRes.data as unknown as { id: string; tva_taux: number | string | null }[])
      if (r.tva_taux !== null) tvaById.set(r.id, Number(r.tva_taux));

  const products = (prodsRes.data ?? []).map((p) => ({
    id: p.id,
    slug: p.slug,
    name: p.name,
    price: Number(p.price),
    promoPrice: p.promo_price === null ? null : Number(p.promo_price),
    image: toWebp(p.image_url ?? IMG.food1),
    imageUrl: p.image_url ?? "",
    gallery: (p.gallery ?? []) as string[],
    available: p.is_available,
    categoryId: p.category_id,
    tagline: p.tagline ?? "",
    description: p.description ?? "",
    videoUrl: p.video_url ?? "",
    videos: videosById.get(p.id) ?? [],
    variants: variantsById.get(p.id),
    supplements: suppsById.get(p.id),
    ingredients: (p.ingredients ?? []) as string[],
    badge: p.badge ?? "",
    featured: p.id === featuredId,
    offerRank: rankById.has(p.id) ? rankById.get(p.id)! : null,
    tvaTaux: tvaById.has(p.id) ? tvaById.get(p.id)! : null,
  }));

  const categories = (catsRes.data ?? []).map((c) => ({
    id: c.id,
    name: c.name,
    emoji: c.emoji ?? "",
    imageUrl: c.image_url ?? "",
    count: products.filter((p) => p.categoryId === c.id).length,
    sortOrder: c.sort_order ?? 0,
    active: c.is_active !== false,
  }));

  return { categories, products };
}

// ---------------------------------------------------------------------------
// Plans d'abonnement — utilisés par le back-office superadmin (équipe Guesto).
// Tarifs mensuels TND : hypothèses de départ (CLAUDE.md), jamais en dur ailleurs.
// ---------------------------------------------------------------------------

export const plans = [
  { name: "Starter", price: 79, features: ["1 restaurant", "Menu illimité", "Commandes temps réel", "3 serveurs"] },
  { name: "Pro", price: 149, features: ["Tout Starter", "Serveurs illimités", "Analytics avancés", "Personnalisation du thème"] },
  { name: "Premium", price: 299, features: ["Tout Pro", "Multi-restaurants", "API & intégrations", "Support prioritaire"] },
];

export const PLAN_PRICES: Record<string, number> = { starter: 79, pro: 149, premium: 299 };

// ---------------------------------------------------------------------------
// Détail d'une commande (panneau latéral de l'écran Commandes)
// ---------------------------------------------------------------------------

export interface AdminOrderDetail {
  id: string;
  number: number;
  table: string;
  status: OrderStatus;
  statusRaw: string;
  payment: PaymentStatus;
  total: number;
  guestCount: number;
  note: string;
  /**
   * Numéro laissé par le convive pour être rappelé (commandes « En ligne »).
   * Vide s'il est sur place, ou tant que le patch
   * supabase/commande-en-ligne-telephone.sql n'est pas joué.
   */
  contactPhone: string;
  time: string;
  server: { name: string; avatar: string } | null;
  items: {
    id: string;
    name: string;
    qty: number;
    unitPrice: number;
    total: number;
    image: string;
    participant: string;
    participantId: string | null;
    note: string;
    /** accepted | pending (ajout client à valider) | rejected (refusé). */
    itemStatus: string;
    /** Consigne du convive pour CE plat (order-item-client-note.sql). */
    clientNote: string;
    /** Remise accordée sur cette ligne (remises-et-annulations.sql). */
    remise: number;
    /** Plat offert — geste commercial, distinct d'une remise à 100 %. */
    offert: boolean;
    /** Pourquoi la ligne a été annulée après envoi. */
    annuleMotif: string;
  }[];
  /**
   * CANAL DE VENTE : `sur_place` · `a_emporter` · `livraison`.
   *
   * Il décide de la présentation en cuisine autant que de la note. Vaut
   * `sur_place` tant que supabase/canaux-de-vente.sql n'est pas joué.
   */
  canal: string;
  /** Adresse de livraison, en texte libre. */
  adresseLivraison: string;
  /** Frais facturés. Ils ENTRENT dans le total, donc dans la commission. */
  fraisLivraison: number;
  /** Quand le convive veut récupérer. Vide = dès que prêt. */
  heureVoulue: string;
  /** Remise accordée sur la NOTE entière. */
  remise: number;
  remiseMotif: string;
  /**
   * Ce qu'il RESTE à encaisser, relu en base. Vaut `total` tant que
   * paiements-multiples.sql n'est pas joué — c'est le comportement d'avant.
   */
  restant: number;
  /**
   * Les règlements partiels et les moyens multiples sont-ils disponibles ?
   *
   * Autrement dit : `paiements-multiples.sql` a-t-il été joué ? Sans cet
   * indicateur, l'interface ne pourrait pas distinguer « note entièrement due »
   * de « fonctionnalité absente », et proposerait un encaissement partiel qui
   * échouerait à l'envoi. Faux, la caisse garde son bouton « espèces » d'avant.
   */
  paiementsAvances: boolean;
  /**
   * Partage de note : ce que doit chaque convive, et ce qu'il a déjà réglé.
   * Vide tant que le patch n'est pas joué.
   */
  repartition: { participantId: string | null; nom: string; du: number; regle: number; restant: number }[];
  participants: { id: string; name: string; isGuest: boolean }[];
  payments: {
    id: string;
    provider: string;
    amount: number;
    state: string;
    at: string;
    participantId: string | null;
  }[];
  timeline: { label: string; at: string | null }[];
}

export async function getOrderDetail(orderId: string): Promise<AdminOrderDetail | null> {
  const supabase = await createClient();
  const owner = await getOwner();

  const { data: o } = await supabase
    .from("orders")
    .select(
      `id, order_number, status, payment_status, total_amount, guest_count, note,
       created_at, submitted_at, confirmed_at, preparing_at, served_at, paid_at, cancelled_at,
       tables ( label ),
       servers ( profiles ( full_name, avatar_url ) ),
       order_participants ( id, display_name, is_guest ),
       order_items ( id, product_name, unit_price, qty, image_url, note, participant_id ),
       payments ( id, provider, amount, state, created_at, participant_id )`,
    )
    .eq("id", orderId)
    .eq("restaurant_id", owner.restaurantId)
    .maybeSingle();

  if (!o) return null;

  // Lecture DÉFENSIVE des colonnes OPTIONNELLES d'order_items :
  // `item_status` (ajouts-a-valider.sql) et `client_note`
  // (order-item-client-note.sql). Requête à part, et repli colonne par
  // colonne : un patch non joué ne doit pas priver la caisse du détail.
  const itemExtraById = new Map<string, { status: string | null; comment: string }>();
  {
    type Extra = { id: string; item_status?: string | null; client_note?: string | null };
    let rows: Extra[] = [];
    const full = await supabase
      .from("order_items")
      .select("id, item_status, client_note")
      .eq("order_id", orderId);
    if (!full.error && full.data) {
      rows = full.data as unknown as Extra[];
    } else {
      const partial = await supabase
        .from("order_items")
        .select("id, item_status")
        .eq("order_id", orderId);
      if (!partial.error && partial.data) rows = partial.data as unknown as Extra[];
    }
    for (const r of rows)
      itemExtraById.set(r.id, { status: r.item_status ?? null, comment: r.client_note ?? "" });
  }

  // Remises, offerts et motifs d'annulation — patch
  // supabase/remises-et-annulations.sql. Requête à part et repli silencieux :
  // avant le patch, la caisse doit continuer d'afficher le détail, simplement
  // sans ces gestes.
  const remiseById = new Map<string, { remise: number; offert: boolean; motif: string }>();
  {
    const r = await supabase
      .from("order_items")
      .select("id, remise_montant, offert, annule_motif")
      .eq("order_id", orderId);
    if (!r.error && r.data)
      for (const x of r.data as unknown as {
        id: string;
        remise_montant: number | string | null;
        offert: boolean | null;
        annule_motif: string | null;
      }[])
        remiseById.set(x.id, {
          remise: Number(x.remise_montant) || 0,
          offert: x.offert === true,
          motif: x.annule_motif ?? "",
        });
  }

  // Canal de vente — colonnes optionnelles (canaux-de-vente.sql). Requête à
  // part : un `select` qui les nomme ferait tomber TOUT le détail de la
  // commande là où le patch n'est pas joué.
  let canal = "sur_place";
  let adresseLivraison = "";
  let fraisLivraison = 0;
  let heureVoulue = "";
  {
    const r = await supabase
      .from("orders")
      .select("canal, adresse_livraison, frais_livraison, heure_voulue")
      .eq("id", orderId)
      .maybeSingle();
    if (!r.error && r.data) {
      const d = r.data as {
        canal: string | null;
        adresse_livraison: string | null;
        frais_livraison: number | string | null;
        heure_voulue: string | null;
      };
      canal = d.canal ?? "sur_place";
      adresseLivraison = (d.adresse_livraison ?? "").trim();
      fraisLivraison = Number(d.frais_livraison) || 0;
      heureVoulue = d.heure_voulue ?? "";
    }
  }

  let remiseNote = 0;
  let remiseNoteMotif = "";
  {
    const r = await supabase
      .from("orders")
      .select("remise_montant, remise_motif")
      .eq("id", orderId)
      .maybeSingle();
    if (!r.error && r.data) {
      const d = r.data as { remise_montant: number | string | null; remise_motif: string | null };
      remiseNote = Number(d.remise_montant) || 0;
      remiseNoteMotif = d.remise_motif ?? "";
    }
  }

  // Ce qui reste dû et le partage par convive — patch
  // supabase/paiements-multiples.sql. Les deux RPC ensemble : ni l'une ni
  // l'autre ne dépend du reste du panneau.
  const [restantRes, repartRes] = await Promise.all([
    supabase.rpc("montant_restant", { p_order: orderId }),
    supabase.rpc("note_repartition", { p_order: orderId }),
  ]);

  // Numéro de rappel : colonne optionnelle (patch
  // commande-en-ligne-telephone.sql). Requête à part — un `select` qui la
  // nomme ferait tomber TOUT le détail de la commande là où le patch n'est pas
  // joué, pour un numéro facultatif.
  let contactPhone = "";
  {
    const tel = await supabase
      .from("orders")
      .select("contact_phone")
      .eq("id", orderId)
      .maybeSingle();
    if (!tel.error && tel.data)
      contactPhone = ((tel.data as { contact_phone: string | null }).contact_phone ?? "").trim();
  }

  type DetailRow = {
    id: string;
    order_number: number | null;
    status: string;
    payment_status: string;
    total_amount: number | string;
    guest_count: number;
    note: string | null;
    created_at: string;
    submitted_at: string | null;
    confirmed_at: string | null;
    preparing_at: string | null;
    served_at: string | null;
    paid_at: string | null;
    cancelled_at: string | null;
    tables: { label: string } | null;
    servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
    order_participants: { id: string; display_name: string; is_guest: boolean }[];
    order_items: {
      id: string;
      product_name: string;
      unit_price: number | string;
      qty: number;
      image_url: string | null;
      note: string | null;
      participant_id: string | null;
    }[];
    payments: {
      id: string;
      provider: string;
      amount: number | string;
      state: string;
      created_at: string;
      participant_id: string | null;
    }[];
  };
  const row = o as unknown as DetailRow;

  const participantName = new Map(row.order_participants.map((p) => [p.id, p.display_name]));

  return {
    id: row.id,
    number: row.order_number ?? 0,
    table: row.tables?.label ?? "—",
    status: STATUS_FR[row.status] ?? "en attente",
    statusRaw: row.status,
    payment: PAYMENT_FR[row.payment_status] ?? "non payée",
    total: Number(row.total_amount),
    guestCount: row.guest_count,
    note: row.note ?? "",
    contactPhone,
    time: timeOfDay(row.submitted_at ?? row.created_at),
    server: row.servers?.profiles
      ? {
          name: row.servers.profiles.full_name ?? "Serveur",
          avatar: toWebp(row.servers.profiles.avatar_url ?? IMG.avatarMan),
        }
      : null,
    items: row.order_items.map((it) => ({
      id: it.id,
      name: it.product_name,
      qty: it.qty,
      unitPrice: Number(it.unit_price),
      total: Number(it.unit_price) * it.qty,
      image: toWebp(it.image_url ?? IMG.food1),
      participant: (it.participant_id && participantName.get(it.participant_id)) || "—",
      participantId: it.participant_id,
      note: it.note ?? "",
      itemStatus: itemExtraById.get(it.id)?.status ?? "accepted",
      clientNote: itemExtraById.get(it.id)?.comment ?? "",
      remise: remiseById.get(it.id)?.remise ?? 0,
      offert: remiseById.get(it.id)?.offert ?? false,
      annuleMotif: remiseById.get(it.id)?.motif ?? "",
    })),
    canal,
    adresseLivraison,
    fraisLivraison,
    heureVoulue,
    remise: remiseNote,
    remiseMotif: remiseNoteMotif,
    // Repli sur le total : avant le patch, « ce qui reste dû » et « le total »
    // sont la même chose — il n'existe pas de règlement partiel.
    paiementsAvances: !restantRes.error && restantRes.data !== null,
    restant:
      !restantRes.error && restantRes.data !== null
        ? Number(restantRes.data)
        : Number(row.total_amount),
    repartition:
      !repartRes.error && Array.isArray(repartRes.data)
        ? (repartRes.data as {
            participant_id: string | null;
            nom: string;
            du: number | string;
            regle: number | string;
            restant: number | string;
          }[]).map((r) => ({
            participantId: r.participant_id,
            nom: r.nom,
            du: Number(r.du) || 0,
            regle: Number(r.regle) || 0,
            restant: Number(r.restant) || 0,
          }))
        : [],
    participants: row.order_participants.map((p) => ({
      id: p.id,
      name: p.display_name,
      isGuest: p.is_guest,
    })),
    payments: row.payments.map((p) => ({
      id: p.id,
      provider: p.provider,
      amount: Number(p.amount),
      state: p.state,
      at: timeOfDay(p.created_at),
      participantId: p.participant_id,
    })),
    timeline: [
      { label: "Envoyée", at: row.submitted_at },
      { label: "Confirmée", at: row.confirmed_at },
      { label: "En préparation", at: row.preparing_at },
      { label: "Prête", at: row.served_at },
      { label: "Payée", at: row.paid_at },
      ...(row.cancelled_at ? [{ label: "Annulée", at: row.cancelled_at }] : []),
    ],
  };
}

// ---------------------------------------------------------------------------
// Thème du restaurant (personnalisation de l'app client)
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Parcours de commande — quelles étapes ce restaurant veut réellement tenir
// ---------------------------------------------------------------------------

/**
 * Les deux étapes que le cycle complet impose et dont un établissement peut se
 * passer. Le CYCLE EN BASE reste le même dans tous les cas : c'est
 * l'application qui enchaîne l'étape sautée (cf. supabase/parcours-commande.sql).
 */
// Les RÈGLES du parcours vivent dans `lib/order-workflow.ts` : les composants
// clients en ont besoin, et ce fichier-ci importe `next/headers`. On les
// ré-exporte pour que les appelants serveur n'aient rien à changer.
export {
  STAGE_ORDER,
  FULL_WORKFLOW,
  nextManualStep,
  readyToCash,
  type OrderWorkflow,
} from "@/lib/order-workflow";

/**
 * Parcours d'un restaurant donné. Lecture DÉFENSIVE : sans le patch
 * supabase/parcours-commande.sql, les colonnes n'existent pas et tout le monde
 * garde le parcours complet — le comportement d'aujourd'hui.
 *
 * `cache()` : la page Commandes l'interroge pour l'en-tête ET pour chaque
 * bouton d'étape ; une seule requête par rendu.
 */
export const getOrderWorkflowFor = cache(
  async (restaurantId: string): Promise<OrderWorkflow> => {
    const supabase = await createClient();
    const { data, error } = await supabase
      .from("restaurants")
      .select("skip_server_confirmation, skip_preparing_step, skip_ready_step")
      .eq("id", restaurantId)
      .maybeSingle();
    if (error || !data) return FULL_WORKFLOW;
    const row = data as {
      skip_server_confirmation?: boolean;
      skip_preparing_step?: boolean;
      skip_ready_step?: boolean;
    };
    return {
      skipConfirmation: row.skip_server_confirmation === true,
      skipPreparing: row.skip_preparing_step === true,
      skipReady: row.skip_ready_step === true,
    };
  },
);

/**
 * Libellé d'un statut, ajusté au parcours du restaurant.
 *
 * Sans étape « Prête », une commande `preparing` est encaissable : afficher
 * « en préparation » à côté d'un bouton « Encaisser » disait deux choses
 * contraires. On la nomme donc par ce qu'il reste à faire.
 *
 * Purement présentationnel : la base garde `preparing`, les statistiques et
 * les horodatages ne bougent pas.
 */
export const displayStatus = (
  status: OrderStatus,
  workflow: OrderWorkflow,
): OrderStatus => {
  // Le libellé suit la même règle que le bouton : dès qu'il ne reste que le
  // paiement, la commande s'annonce « à encaisser », qu'on soit arrivé là par
  // « confirmée » ou par « en préparation ».
  const brut =
    status === "confirmée"
      ? "confirmed"
      : status === "en préparation"
        ? "preparing"
        : "";
  return brut && readyToCash(brut, workflow) ? "à encaisser" : status;
};

/** Parcours du restaurant de l'owner connecté. */
export const getOrderWorkflow = cache(async (): Promise<OrderWorkflow> => {
  const owner = await getOwnerScope();
  return getOrderWorkflowFor(owner.restaurantId);
});

export interface RestaurantTheme {
  primary: string;
  secondary: string;
  font: string;
  logoUrl: string;
  /** Arrière-plan de l'écran d'accueil client (bienvenue). */
  coverUrl: string;
  /** Photos du profil public (galerie dédiée — restaurant-gallery.sql). */
  gallery: string[];
  restaurantName: string;
  /** Identité figée après la 1re publication — seul le superadmin peut rouvrir. */
  locked: boolean;
  /** Liens publics proposés au client après paiement (patch
   *  restaurant-social-links.sql). Vides tant qu'ils n'ont pas été posés. */
  googleMapsUrl: string;
  instagramUrl: string;
  facebookUrl: string;
}

export async function getRestaurantTheme(): Promise<RestaurantTheme> {
  const supabase = await createClient();
  const owner = await getOwner();

  // `gallery` n'existe qu'après le patch restaurant-gallery.sql : lecture
  // défensive — sans lui, on relit sans la colonne plutôt que d'échouer.
  let { data } = await supabase
    .from("restaurants")
    .select("name, accent_color, logo_url, cover_url, gallery, theme, theme_locked")
    .eq("id", owner.restaurantId)
    .maybeSingle();
  if (!data) {
    ({ data } = await supabase
      .from("restaurants")
      .select("name, accent_color, logo_url, cover_url, theme, theme_locked")
      .eq("id", owner.restaurantId)
      .maybeSingle());
  }

  const row = (data ?? {}) as {
    name?: string;
    accent_color?: string | null;
    logo_url?: string | null;
    cover_url?: string | null;
    gallery?: string[] | null;
    theme?: unknown;
    theme_locked?: boolean | null;
  };
  const theme = (row.theme ?? {}) as { primary?: string; secondary?: string; font?: string };
  return {
    primary: theme.primary ?? row.accent_color ?? "#F4682E",
    secondary: theme.secondary ?? "#F8964F",
    font: theme.font ?? "Poppins",
    logoUrl: row.logo_url ?? "",
    coverUrl: row.cover_url ?? "",
    gallery: row.gallery ?? [],
    restaurantName: row.name ?? "",
    locked: row.theme_locked === true,
    ...(await readSocialLinks(owner.restaurantId)),
  };
}

/**
 * Liens publics du restaurant, en requête SÉPARÉE : ces colonnes n'existent
 * qu'une fois `restaurant-social-links.sql` appliqué. Les mêler à la lecture
 * du thème ferait échouer toute la page de personnalisation avant le patch.
 */
async function readSocialLinks(restaurantId: string): Promise<{
  googleMapsUrl: string;
  instagramUrl: string;
  facebookUrl: string;
}> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("restaurants")
    .select("google_maps_url, instagram_url, facebook_url")
    .eq("id", restaurantId)
    .maybeSingle();
  if (error || !data) return { googleMapsUrl: "", instagramUrl: "", facebookUrl: "" };
  const r = data as { google_maps_url?: string | null; instagram_url?: string | null; facebook_url?: string | null };
  return {
    googleMapsUrl: r.google_maps_url ?? "",
    instagramUrl: r.instagram_url ?? "",
    facebookUrl: r.facebook_url ?? "",
  };
}

// ---------------------------------------------------------------------------
// Identité fiscale (supabase/tva.sql)
// ---------------------------------------------------------------------------

export interface IdentiteFiscale {
  matriculeFiscal: string;
  raisonSociale: string;
  adresseFiscale: string;
  /** Taux appliqué aux produits qui n'en fixent pas. */
  tvaTauxDefaut: number;
  /** `false` quand supabase/tva.sql n'a pas encore été joué. */
  disponible: boolean;
}

/**
 * Mentions fiscales imprimées en pied de ticket.
 *
 * Lecture à part de `getRestaurantTheme` : ce sont des colonnes d'un patch
 * (tva.sql) qui peut ne pas être joué, et l'écran des paramètres doit
 * l'annoncer clairement plutôt que de tomber.
 */
export async function getIdentiteFiscale(): Promise<IdentiteFiscale> {
  const vide: IdentiteFiscale = {
    matriculeFiscal: "",
    raisonSociale: "",
    adresseFiscale: "",
    tvaTauxDefaut: 19,
    disponible: false,
  };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data, error } = await supabase
    .from("restaurants")
    .select("matricule_fiscal, raison_sociale, adresse_fiscale, tva_taux_defaut")
    .eq("id", owner.restaurantId)
    .maybeSingle();

  if (error || !data) return vide;

  const r = data as unknown as {
    matricule_fiscal: string | null;
    raison_sociale: string | null;
    adresse_fiscale: string | null;
    tva_taux_defaut: number | string | null;
  };

  return {
    matriculeFiscal: r.matricule_fiscal ?? "",
    raisonSociale: r.raison_sociale ?? "",
    adresseFiscale: r.adresse_fiscale ?? "",
    tvaTauxDefaut: Number(r.tva_taux_defaut ?? 19),
    disponible: true,
  };
}

// ---------------------------------------------------------------------------
// Ticket de production / reçu (impression 80 mm)
// ---------------------------------------------------------------------------

export interface TicketLigne {
  id: string;
  name: string;
  qty: number;
  /** Type et suppléments choisis (« Fraise, + 2 × Nutella »). */
  note: string;
  /** Consigne du convive pour CE plat — souvent une allergie. */
  clientNote: string;
  diner: string;
  unitPrice: number;
  total: number;
}

export interface TicketTva {
  taux: number;
  baseHt: number;
  montantTva: number;
  totalTtc: number;
}

export interface Ticket {
  orderId: string;
  number: number;
  table: string;
  heure: string;
  restaurant: string;
  /** Nom de la station quand le ticket est découpé pour un poste ; vide sinon. */
  station: string;
  /**
   * `true` = ticket de PRODUCTION (une station) : pas de prix, la cuisine n'en
   * a pas l'usage. `false` = reçu complet, avec prix et ventilation TVA.
   */
  production: boolean;
  lignes: TicketLigne[];
  total: number;
  tva: TicketTva[];
  fiscal: IdentiteFiscale;
}

/**
 * Ce qu'une station doit préparer pour UNE commande — ou le reçu complet.
 *
 * Le découpage est la raison d'être de cette fonction : le bar n'a rien à faire
 * des desserts. Sans `stationId`, le ticket porte toute la commande avec ses
 * prix et sa TVA — c'est le reçu remis au client, et la réimpression depuis le
 * back-office.
 *
 * Les lignes REFUSÉES par le serveur sont exclues : elles ne doivent jamais
 * atteindre la production, ni être facturées.
 */
export async function getTicket(orderId: string, stationId?: string): Promise<Ticket | null> {
  if (!orderId) return null;
  const supabase = await createClient();
  const owner = await getOwner();

  const { data: commande } = await supabase
    .from("orders")
    .select("id, order_number, created_at, submitted_at, confirmed_at, tables ( label )")
    .eq("id", orderId)
    .maybeSingle();
  if (!commande) return null;

  // Tout part ENSEMBLE : aucune de ces lectures ne dépend des autres, et un
  // ticket doit sortir vite — c'est un geste de service, pas une page web.
  const [articles, convives, station, fiscal, ventilation] = await Promise.all([
    supabase
      .from("order_items")
      .select("id, product_id, product_name, qty, unit_price, note, participant_id")
      .eq("order_id", orderId)
      .order("id"),
    supabase.from("order_participants").select("id, display_name").eq("order_id", orderId),
    stationId
      ? supabase.from("stations").select("name, category_ids").eq("id", stationId).maybeSingle()
      : Promise.resolve({ data: null, error: null }),
    getIdentiteFiscale(),
    // Ventilation TVA (supabase/tva.sql). Absente = pas de pied fiscal, mais le
    // ticket sort quand même : une cuisine ne doit jamais attendre un patch.
    supabase.rpc("order_tva", { p_order: orderId }),
  ]);

  type Article = {
    id: string;
    product_id: string | null;
    product_name: string;
    qty: number;
    unit_price: number | string;
    note: string | null;
    participant_id: string | null;
  };
  let lignes = (articles.data ?? []) as unknown as Article[];

  // Colonnes OPTIONNELLES (order-item-client-note.sql, ajouts-a-valider.sql) :
  // requête à part, car un `select` qui les nomme échouerait en bloc là où le
  // patch n'est pas joué — et un ticket qui ne sort pas arrête la cuisine.
  const extra = new Map<string, { clientNote: string; statut: string }>();
  {
    const r = await supabase
      .from("order_items")
      .select("id, client_note, item_status")
      .eq("order_id", orderId);
    if (!r.error && r.data)
      for (const x of r.data as unknown as {
        id: string;
        client_note: string | null;
        item_status: string | null;
      }[])
        extra.set(x.id, { clientNote: x.client_note ?? "", statut: x.item_status ?? "accepted" });
  }

  lignes = lignes.filter((l) => (extra.get(l.id)?.statut ?? "accepted") !== "rejected");

  // DÉCOUPAGE PAR STATION. Tableau de catégories VIDE = tout le menu (même
  // convention que `assigned_tables`) : on ne filtre rien dans ce cas.
  const cats = ((station.data as { category_ids?: string[] } | null)?.category_ids ?? []) as string[];
  if (stationId && cats.length > 0) {
    const ids = lignes.map((l) => l.product_id).filter((v): v is string => !!v);
    const parProduit = new Map<string, string | null>();
    if (ids.length) {
      const { data: produits } = await supabase
        .from("products")
        .select("id, category_id")
        .in("id", ids);
      for (const p of (produits ?? []) as unknown as { id: string; category_id: string | null }[])
        parProduit.set(p.id, p.category_id);
    }
    lignes = lignes.filter((l) => l.product_id && cats.includes(parProduit.get(l.product_id) ?? ""));
  }

  const nomConvive = new Map(
    ((convives.data ?? []) as unknown as { id: string; display_name: string }[]).map((p) => [
      p.id,
      p.display_name,
    ]),
  );

  const mapped: TicketLigne[] = lignes.map((l) => ({
    id: l.id,
    name: l.product_name,
    qty: l.qty,
    note: (l.note ?? "").trim(),
    clientNote: (extra.get(l.id)?.clientNote ?? "").trim(),
    diner: (l.participant_id && nomConvive.get(l.participant_id)) || "client_anonyme",
    unitPrice: Number(l.unit_price),
    total: Number(l.unit_price) * l.qty,
  }));

  const tva: TicketTva[] =
    ventilation.error || !ventilation.data
      ? []
      : (ventilation.data as unknown as {
          taux: number | string;
          base_ht: number | string;
          montant_tva: number | string;
          total_ttc: number | string;
        }[]).map((v) => ({
          taux: Number(v.taux),
          baseHt: Number(v.base_ht),
          montantTva: Number(v.montant_tva),
          totalTtc: Number(v.total_ttc),
        }));

  return {
    orderId,
    number: (commande.order_number as number) ?? 0,
    table: ((commande.tables as unknown as { label: string } | null)?.label ?? "—").replace(/^T/i, ""),
    heure: timeOfDay(
      (commande.confirmed_at as string) ??
        (commande.submitted_at as string) ??
        (commande.created_at as string),
    ),
    restaurant: owner.restaurantName,
    station: ((station.data as { name?: string } | null)?.name ?? "").trim(),
    production: !!stationId,
    lignes: mapped,
    total: mapped.reduce((s, l) => s + l.total, 0),
    tva,
    fiscal,
  };
}

// ---------------------------------------------------------------------------
// Stations de production (supabase/stations.sql)
// ---------------------------------------------------------------------------

export interface AdminStation {
  id: string;
  name: string;
  /** `printer` = ticket papier (caisse Windows) · `display` = écran de poste. */
  kind: "printer" | "display";
  /** Catégories couvertes. VIDE = TOUT le menu — même convention que
   *  `assigned_tables` : un tableau vide ne veut pas dire « rien ». */
  categoryIds: string[];
  /** Code d'appairage d'un écran. Vide pour une imprimante. */
  pairingCode: string;
  active: boolean;
  sortOrder: number;
}

/**
 * Postes du restaurant, dans l'ordre d'affichage.
 *
 * Lecture DÉFENSIVE : la table n'existe que si `supabase/stations.sql` a été
 * joué. Sans le patch, la page annonce « aucun poste » au lieu de faire tomber
 * tout le back-office pour une fonctionnalité pas encore activée.
 */
export async function getStations(): Promise<AdminStation[]> {
  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data, error } = await supabase
    .from("stations")
    .select("id, name, kind, category_ids, pairing_code, is_active, sort_order")
    .eq("restaurant_id", owner.restaurantId)
    .order("sort_order")
    .order("created_at");

  if (error || !data) return [];

  type Row = {
    id: string;
    name: string;
    kind: string;
    category_ids: string[] | null;
    pairing_code: string | null;
    is_active: boolean;
    sort_order: number;
  };

  return (data as unknown as Row[]).map((s) => ({
    id: s.id,
    name: s.name,
    kind: s.kind === "display" ? "display" : "printer",
    categoryIds: s.category_ids ?? [],
    pairingCode: s.pairing_code ?? "",
    active: s.is_active,
    sortOrder: s.sort_order,
  }));
}

// ---------------------------------------------------------------------------
// Fond de caisse et rapports X / Z (supabase/caisse-sessions.sql)
// ---------------------------------------------------------------------------

/** Une plage de remise automatique (supabase/happy-hour.sql). */
export interface HappyHour {
  id: string;
  nom: string;
  /** 0 = dimanche … 6 = samedi. VIDE = tous les jours. */
  jours: number[];
  debut: string;
  fin: string;
  remisePourcent: number;
  /** VIDE = toute la carte. */
  categoryIds: string[];
  actif: boolean;
}

/**
 * Les plages du restaurant, et le fuseau qui les interprète.
 *
 * `disponible: false` quand supabase/happy-hour.sql n'est pas joué — l'écran
 * le dit alors, au lieu d'afficher une liste vide qui laisserait croire qu'il
 * n'y a rien de configuré.
 */
export async function getHappyHours(): Promise<{
  plages: HappyHour[];
  fuseau: string;
  disponible: boolean;
}> {
  const supabase = await createClient();
  const owner = await getOwner();

  const [plagesRes, restoRes] = await Promise.all([
    supabase
      .from("happy_hours")
      .select("id, nom, jours, debut, fin, remise_pourcent, category_ids, actif")
      .eq("restaurant_id", owner.restaurantId)
      .order("debut"),
    supabase.from("restaurants").select("fuseau").eq("id", owner.restaurantId).maybeSingle(),
  ]);

  if (plagesRes.error) return { plages: [], fuseau: "Africa/Tunis", disponible: false };

  return {
    plages: (plagesRes.data ?? []).map((h) => {
      const r = h as unknown as {
        id: string;
        nom: string;
        jours: number[] | null;
        debut: string;
        fin: string;
        remise_pourcent: number | string;
        category_ids: string[] | null;
        actif: boolean;
      };
      return {
        id: r.id,
        nom: r.nom,
        jours: r.jours ?? [],
        // Postgres renvoie « 17:00:00 » ; un `<input type="time">` veut « 17:00 ».
        debut: String(r.debut).slice(0, 5),
        fin: String(r.fin).slice(0, 5),
        remisePourcent: Number(r.remise_pourcent) || 0,
        categoryIds: r.category_ids ?? [],
        actif: r.actif !== false,
      };
    }),
    fuseau:
      (!restoRes.error && (restoRes.data as { fuseau?: string } | null)?.fuseau) ||
      "Africa/Tunis",
    disponible: true,
  };
}

export interface RapportCaisse {
  sessionId: string;
  numeroZ: number | null;
  ouverteLe: string;
  fermeeLe: string | null;
  cloturee: boolean;
  fondInitial: number;
  totalVentes: number;
  totalEspeces: number;
  totalAutres: number;
  nbCommandes: number;
  entrees: number;
  sorties: number;
  /**
   * POURBOIRES du service — hors chiffre d'affaires, donc jamais additionnés
   * aux ventes. Zéro tant que supabase/pourboires.sql n'est pas joué.
   */
  pourboiresEspeces: number;
  pourboiresAutres: number;
  pourboiresTotal: number;
  /**
   * Ce qui DEVRAIT être dans le tiroir : fond + espèces + pourboires en
   * espèces + entrées − sorties.
   *
   * Les pourboires en espèces y sont parce qu'ils y sont PHYSIQUEMENT. Les
   * omettre ferait apparaître un excédent tous les soirs — et un écart qu'on
   * voit tous les soirs est un écart que personne ne regarde plus.
   */
  especesAttendues: number;
  especesComptees: number | null;
  /** `comptées − attendues`. 0 = la caisse tombe juste. `null` avant clôture. */
  ecart: number | null;
  ventilationTva: { taux: number; base_ht: number; tva: number; ttc: number }[];
}

export interface EtatCaisse {
  /** Session ouverte, avec son rapport X à l'instant. `null` = caisse fermée. */
  ouverte: RapportCaisse | null;
  /** Les derniers Z, du plus récent au plus ancien. */
  historique: { id: string; numeroZ: number; fermeeLe: string; totalVentes: number; ecart: number | null }[];
  /** `false` quand supabase/caisse-sessions.sql n'a pas encore été joué. */
  disponible: boolean;
}

function versRapport(j: Record<string, unknown>): RapportCaisse {
  const n = (v: unknown) => Number(v ?? 0);
  return {
    sessionId: String(j.session_id ?? ""),
    numeroZ: j.numero_z === null || j.numero_z === undefined ? null : Number(j.numero_z),
    ouverteLe: String(j.ouverte_le ?? ""),
    fermeeLe: j.fermee_le ? String(j.fermee_le) : null,
    cloturee: j.cloturee === true,
    fondInitial: n(j.fond_initial),
    totalVentes: n(j.total_ventes),
    totalEspeces: n(j.total_especes),
    totalAutres: n(j.total_autres),
    nbCommandes: n(j.nb_commandes),
    entrees: n(j.entrees),
    sorties: n(j.sorties),
    pourboiresEspeces: n(j.pourboires_especes),
    pourboiresAutres: n(j.pourboires_autres),
    pourboiresTotal: n(j.pourboires_total),
    especesAttendues: n(j.especes_attendues),
    especesComptees: j.especes_comptees === null || j.especes_comptees === undefined ? null : n(j.especes_comptees),
    ecart: j.ecart === null || j.ecart === undefined ? null : n(j.ecart),
    ventilationTva: Array.isArray(j.ventilation_tva)
      ? (j.ventilation_tva as { taux: number; base_ht: number; tva: number; ttc: number }[])
      : [],
  };
}

/**
 * État de la caisse : le service en cours (rapport X vivant) et les derniers Z.
 *
 * Lecture DÉFENSIVE : sans le patch, la page l'annonce au lieu de faire tomber
 * le back-office.
 */
export async function getEtatCaisse(): Promise<EtatCaisse> {
  const vide: EtatCaisse = { ouverte: null, historique: [], disponible: false };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: sessions, error } = await supabase
    .from("caisse_sessions")
    .select("id, numero_z, fermee_le, total_ventes, especes_comptees, fond_initial, total_especes")
    .eq("restaurant_id", owner.restaurantId)
    .order("ouverte_le", { ascending: false })
    .limit(20);

  if (error) return vide;

  type Row = {
    id: string;
    numero_z: number | null;
    fermee_le: string | null;
    total_ventes: number | string | null;
    especes_comptees: number | string | null;
    fond_initial: number | string | null;
    total_especes: number | string | null;
  };
  const lignes = (sessions ?? []) as unknown as Row[];
  const enCours = lignes.find((s) => s.fermee_le === null);

  // Le rapport X est CALCULÉ, pas lu : une session ouverte n'a pas encore de
  // totaux figés, et c'est justement ce qu'on veut voir bouger pendant le
  // service.
  let ouverte: RapportCaisse | null = null;
  if (enCours) {
    const { data: rapport } = await supabase.rpc("caisse_rapport", { p_session: enCours.id });
    if (rapport) ouverte = versRapport(rapport as Record<string, unknown>);
  }

  return {
    ouverte,
    historique: lignes
      .filter((s) => s.fermee_le !== null && s.numero_z !== null)
      .map((s) => ({
        id: s.id,
        numeroZ: Number(s.numero_z),
        fermeeLe: String(s.fermee_le),
        totalVentes: Number(s.total_ventes ?? 0),
        ecart:
          s.especes_comptees === null
            ? null
            : Number(s.especes_comptees) - (Number(s.fond_initial ?? 0) + Number(s.total_especes ?? 0)),
      })),
    disponible: true,
  };
}
