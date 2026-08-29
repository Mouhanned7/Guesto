import { cache } from "react";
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
    supabase.from("restaurants").select("id, name, logo_url").eq("owner_id", user.id).limit(1).single(),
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
  };
});

// ---------------------------------------------------------------------------
// Commandes
// ---------------------------------------------------------------------------

export type OrderStatus =
  | "en attente"
  | "confirmée"
  | "en préparation"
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

  const [linksRes, tablesRes, ratingsRes, ordersRes] = await Promise.all([
    supabase
      .from("server_restaurant_links")
      .select(
        "id, status, assigned_tables, servers ( id, unique_server_id, profiles ( full_name, avatar_url ) )",
      )
      .eq("restaurant_id", owner.restaurantId)
      .in("status", ["active", "pending"]),
    supabase.from("tables").select("id, label").eq("restaurant_id", owner.restaurantId),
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

export async function getAdminTables(): Promise<AdminTable[]> {
  const supabase = await createClient();
  const owner = await getOwner();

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
      orderStep: TABLE_STEP[order.status],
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
}

export interface AdminProduct {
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
}

export async function getAdminMenu(): Promise<{
  categories: AdminCategory[];
  products: AdminProduct[];
}> {
  const supabase = await createClient();
  const owner = await getOwner();

  const [catsRes, prodsRes] = await Promise.all([
    supabase
      .from("categories")
      .select("id, name, emoji, image_url, sort_order")
      .eq("restaurant_id", owner.restaurantId)
      .order("sort_order"),
    supabase
      .from("products")
      .select(
        "id, slug, name, price, promo_price, image_url, gallery, is_available, category_id, sort_order, tagline, description, video_url, ingredients, badge",
      )
      .eq("restaurant_id", owner.restaurantId)
      .order("sort_order"),
  ]);

  if (catsRes.error || prodsRes.error)
    throw new Error(
      `Chargement du menu impossible : ${(catsRes.error ?? prodsRes.error)!.message}`,
    );

  // Lecture DÉFENSIVE de `videos` (colonne ajoutée par supabase/product-media.sql).
  // Requête séparée : si la colonne n'existe pas encore, on retombe sur {} sans
  // faire échouer tout le chargement du menu.
  const videosById = new Map<string, string[]>();
  try {
    const { data: vids, error: vErr } = await supabase
      .from("products")
      .select("id, videos")
      .eq("restaurant_id", owner.restaurantId);
    if (!vErr && vids)
      for (const v of vids as { id: string; videos: string[] | null }[])
        if (Array.isArray(v.videos)) videosById.set(v.id, v.videos);
  } catch {
    /* colonne `videos` absente (patch non appliqué) → dégradation gracieuse */
  }

  // Lecture DÉFENSIVE de `variants` (patch supabase/product-variants.sql) —
  // même schéma que `videos` : le formulaire produit doit se pré-remplir, mais
  // jamais empêcher le menu de charger si le patch n'a pas été joué.
  const variantsById = new Map<string, string[]>();
  try {
    const { data: vars, error: vErr } = await supabase
      .from("products")
      .select("id, variants")
      .eq("restaurant_id", owner.restaurantId)
      .not("variants", "is", null);
    if (!vErr && vars)
      for (const v of vars as { id: string; variants: string[] | null }[])
        if (v.variants?.length) variantsById.set(v.id, v.variants);
  } catch {
    /* colonne `variants` absente → aucun produit à déclinaisons */
  }

  // Lecture DÉFENSIVE de `supplements` (patch product-supplements.sql).
  const suppsById = new Map<string, { name: string; price: number }[]>();
  try {
    const { data: sup, error: sErr } = await supabase
      .from("products")
      .select("id, supplements")
      .eq("restaurant_id", owner.restaurantId)
      .not("supplements", "is", null);
    if (!sErr && sup)
      for (const r of sup as { id: string; supplements: { name: string; price: number }[] | null }[])
        if (r.supplements?.length) suppsById.set(r.id, r.supplements);
  } catch {
    /* colonne absente → aucun supplément */
  }

  // Lecture DÉFENSIVE de `featured` (patch supabase/offre-a-la-une.sql) : si
  // la colonne n'existe pas encore, aucun produit n'est étoilé — le menu se
  // charge normalement.
  let featuredId: string | null = null;
  {
    const { data: feat, error: fErr } = await supabase
      .from("products")
      .select("id")
      .eq("restaurant_id", owner.restaurantId)
      .eq("featured", true)
      .limit(1)
      .maybeSingle();
    if (!fErr && feat) featuredId = feat.id;
  }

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
  }));

  const categories = (catsRes.data ?? []).map((c) => ({
    id: c.id,
    name: c.name,
    emoji: c.emoji ?? "",
    imageUrl: c.image_url ?? "",
    count: products.filter((p) => p.categoryId === c.id).length,
    sortOrder: c.sort_order ?? 0,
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
    note: string;
    /** accepted | pending (ajout client à valider) | rejected (refusé). */
    itemStatus: string;
  }[];
  participants: { name: string; isGuest: boolean }[];
  payments: { provider: string; amount: number; state: string; at: string }[];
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
       payments ( provider, amount, state, created_at )`,
    )
    .eq("id", orderId)
    .eq("restaurant_id", owner.restaurantId)
    .maybeSingle();

  if (!o) return null;

  // Lecture DÉFENSIVE de item_status (patch supabase/ajouts-a-valider.sql) :
  // requête séparée pour que le détail s'affiche aussi AVANT le patch.
  const itemStatusById = new Map<string, string>();
  {
    const { data: st, error: stErr } = await supabase
      .from("order_items")
      .select("id, item_status")
      .eq("order_id", orderId);
    if (!stErr && st)
      for (const r of st as { id: string; item_status: string | null }[])
        if (r.item_status) itemStatusById.set(r.id, r.item_status);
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
    payments: { provider: string; amount: number | string; state: string; created_at: string }[];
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
      note: it.note ?? "",
      itemStatus: itemStatusById.get(it.id) ?? "accepted",
    })),
    participants: row.order_participants.map((p) => ({
      name: p.display_name,
      isGuest: p.is_guest,
    })),
    payments: row.payments.map((p) => ({
      provider: p.provider,
      amount: Number(p.amount),
      state: p.state,
      at: timeOfDay(p.created_at),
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
  };
}
