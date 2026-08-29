import { cache } from "react";
import { createClient, getAuthUser } from "@/lib/supabase/server";
import { IMG, toWebp } from "./images";
import { REMOTE_TABLE_LABEL } from "@/lib/qr-config";

/**
 * Couche de données du back-office SUPERADMIN (équipe Guesto).
 * Lecture transverse à tous les restaurants — autorisée par les policies
 * `is_admin()` de supabase/backoffice.sql (clé anon + JWT admin, pas de
 * service_role côté app).
 */

export interface AdminInfo {
  id: string;
  name: string;
  avatar: string;
}

/**
 * Le superadmin dépend du patch supabase/backoffice.sql (colonne
 * restaurants.is_active + policies is_admin()). Ce test détecte un projet
 * où le patch n'a pas encore été exécuté pour afficher un écran d'aide au
 * lieu d'un crash (code Postgres 42703 : colonne inexistante).
 */
export const isBackofficeSchemaReady = cache(async (): Promise<boolean> => {
  const supabase = await createClient();
  const { error } = await supabase.from("restaurants").select("is_active").limit(1);
  return !error;
});

export const getAdminInfo = cache(async (): Promise<AdminInfo> => {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) throw new Error("Aucune session superadmin.");

  const { data: profile } = await supabase
    .from("profiles")
    .select("full_name, avatar_url")
    .eq("id", user.id)
    .single();

  return {
    id: user.id,
    name: profile?.full_name ?? user.email ?? "Équipe Guesto",
    avatar: toWebp(profile?.avatar_url ?? IMG.avatarMan),
  };
});

// ---------------------------------------------------------------------------
// KPIs plateforme
// ---------------------------------------------------------------------------

export interface PlatformStats {
  restaurantCount: number;
  activeRestaurants: number;
  gmv30: number; // volume d'affaires encaissé (30 j)
  commission30: number; // part Guesto sur commandes (30 j)
  mrr: number; // abonnements actifs
  ordersToday: number;
  clientCount: number;
  serverCount: number;
  pendingVerifications: number;
  topRestaurants: { name: string; city: string; revenue: number; orders: number }[];
}

export async function getPlatformStats(): Promise<PlatformStats> {
  const supabase = await createClient();

  const monthAgo = new Date(Date.now() - 30 * 24 * 3600 * 1000).toISOString();
  const startOfToday = new Date();
  startOfToday.setHours(0, 0, 0, 0);

  const [restosRes, ordersRes, revenuesRes, subsRes, profilesRes, serversRes] = await Promise.all([
    supabase.from("restaurants").select("id, name, city, is_active"),
    supabase
      .from("orders")
      .select("restaurant_id, status, total_amount, created_at")
      .neq("status", "selection")
      .gte("created_at", monthAgo),
    supabase
      .from("platform_revenues")
      .select("kind, amount, created_at")
      .gte("created_at", monthAgo),
    supabase.from("subscriptions").select("price_tnd, status"),
    supabase.from("profiles").select("role"),
    supabase.from("servers").select("id, verification_status"),
  ]);

  if (restosRes.error)
    throw new Error(`Chargement des stats impossible : ${restosRes.error.message}`);

  const restaurants = restosRes.data ?? [];
  const orders = ordersRes.data ?? [];
  const paid = orders.filter((o) => o.status === "paid");

  const revenueByResto = new Map<string, { revenue: number; orders: number }>();
  for (const o of paid) {
    const cur = revenueByResto.get(o.restaurant_id) ?? { revenue: 0, orders: 0 };
    cur.revenue += Number(o.total_amount);
    cur.orders += 1;
    revenueByResto.set(o.restaurant_id, cur);
  }

  const roles = (profilesRes.data ?? []).map((p) => p.role);

  return {
    restaurantCount: restaurants.length,
    activeRestaurants: restaurants.filter((r) => r.is_active !== false).length,
    gmv30: paid.reduce((s, o) => s + Number(o.total_amount), 0),
    commission30: (revenuesRes.data ?? [])
      .filter((r) => r.kind === "commission")
      .reduce((s, r) => s + Number(r.amount), 0),
    mrr: (subsRes.data ?? [])
      .filter((s) => ["active", "trialing"].includes(s.status))
      .reduce((s, sub) => s + Number(sub.price_tnd), 0),
    // Annulées exclues : une commande annulée ne compte dans aucun total.
    ordersToday: orders.filter(
      (o) => o.status !== "cancelled" && new Date(o.created_at) >= startOfToday,
    ).length,
    clientCount: roles.filter((r) => r === "client").length,
    serverCount: (serversRes.data ?? []).length,
    pendingVerifications: (serversRes.data ?? []).filter(
      (s) => s.verification_status === "pending",
    ).length,
    topRestaurants: restaurants
      .map((r) => ({
        name: r.name,
        city: r.city ?? "—",
        revenue: revenueByResto.get(r.id)?.revenue ?? 0,
        orders: revenueByResto.get(r.id)?.orders ?? 0,
      }))
      .sort((a, b) => b.revenue - a.revenue)
      .slice(0, 5),
  };
}

// ---------------------------------------------------------------------------
// Restaurants partenaires
// ---------------------------------------------------------------------------

export interface PlatformRestaurant {
  id: string;
  name: string;
  slug: string;
  city: string;
  ownerId: string;
  ownerName: string;
  ownerEmail: string;
  isActive: boolean;
  /** Personnalisation figée (nom/logo/thème) — modifiable par l'équipe Guesto. */
  themeLocked: boolean;
  /** Identité visuelle actuelle, éditable depuis le superadmin. */
  primary: string;
  secondary: string;
  font: string;
  logoUrl: string;
  /** Arrière-plan de l'écran d'accueil client. */
  coverUrl: string;
  /** Liens publics proposés au client après paiement (notation). */
  googleMapsUrl: string;
  instagramUrl: string;
  facebookUrl: string;
  plan: string | null;
  subscriptionStatus: string | null;
  tableCount: number;
  orders30: number;
  /** Commandes payées des 30 jours PRÉCÉDENTS (J-60 → J-30) — pour la tendance. */
  ordersPrev30: number;
  /** Clients distincts (comptes/sessions) des 30 derniers jours. */
  clients30: number;
  clientsPrev30: number;
  revenue30: number;
  /** Carte seule (fast-food) — supabase/carte-seule.sql. */
  menuOnly: boolean;
  /**
   * Jeton QR de la table « En ligne » — celle dont le lien se partage hors
   * salle. `null` tant qu'elle n'existe pas : un fast-food sans back-office
   * n'a personne pour la créer, c'est le superadmin qui s'en charge.
   */
  remoteToken: string | null;
  createdAt: string;
}

export async function getAllRestaurants(): Promise<PlatformRestaurant[]> {
  const supabase = await createClient();
  const monthAgo = new Date(Date.now() - 30 * 24 * 3600 * 1000).toISOString();
  // Fenêtre doublée : les 30 jours précédents servent de base de comparaison
  // (tendance commandes/clients affichée dans la liste).
  const twoMonthsAgo = new Date(Date.now() - 60 * 24 * 3600 * 1000).toISOString();

  const [restosRes, subsRes, tablesRes, ordersRes, linksRes, modesRes] = await Promise.all([
    supabase
      .from("restaurants")
      .select("id, name, slug, city, owner_id, is_active, theme_locked, accent_color, logo_url, cover_url, theme, created_at, profiles!restaurants_owner_id_fkey ( full_name, email )")
      .order("created_at"),
    supabase.from("subscriptions").select("restaurant_id, plan, status"),
    // `qr_token` et `label` en plus : le superadmin doit pouvoir montrer (et
    // créer) le QR de la table « En ligne » de chaque établissement.
    supabase.from("tables").select("restaurant_id, label, qr_token"),
    supabase
      .from("orders")
      .select("restaurant_id, status, total_amount, created_by, created_at")
      .neq("status", "selection")
      .gte("created_at", twoMonthsAgo),
    // Requête séparée : ces colonnes n'existent qu'une fois
    // `supabase/restaurant-social-links.sql` exécuté. Isolée ainsi, leur
    // absence laisse le reste de l'écran fonctionner normalement.
    supabase.from("restaurants").select("id, google_maps_url, instagram_url, facebook_url"),
    // Idem pour le mode : la colonne vient de supabase/carte-seule.sql. Isolée,
    // son absence ne prive que d'elle-même.
    supabase.from("restaurants").select("id, menu_only"),
  ]);

  if (restosRes.error)
    throw new Error(`Chargement des restaurants impossible : ${restosRes.error.message}`);

  const subByResto = new Map(
    (subsRes.data ?? []).map((s) => [s.restaurant_id, { plan: s.plan, status: s.status }]),
  );
  const linksByResto = new Map(
    ((linksRes.data ?? []) as { id: string; google_maps_url: string | null; instagram_url: string | null; facebook_url: string | null }[]).map(
      (r) => [r.id, r],
    ),
  );
  const tableCount = new Map<string, number>();
  for (const t of tablesRes.data ?? [])
    tableCount.set(t.restaurant_id, (tableCount.get(t.restaurant_id) ?? 0) + 1);
  type OrderAgg = {
    orders: number;
    ordersPrev: number;
    revenue: number;
    clients: Set<string>;
    clientsPrev: Set<string>;
  };
  const orderAgg = new Map<string, OrderAgg>();
  type OrderRow = {
    restaurant_id: string;
    status: string;
    total_amount: number | string;
    created_by: string | null;
    created_at: string;
  };
  for (const o of (ordersRes.data ?? []) as unknown as OrderRow[]) {
    const cur =
      orderAgg.get(o.restaurant_id) ??
      { orders: 0, ordersPrev: 0, revenue: 0, clients: new Set<string>(), clientsPrev: new Set<string>() };
    const recent = o.created_at >= monthAgo;
    // Commandes/CA : payées uniquement (même définition qu'avant).
    if (o.status === "paid") {
      if (recent) {
        cur.orders += 1;
        cur.revenue += Number(o.total_amount);
      } else {
        cur.ordersPrev += 1;
      }
    }
    // Clients : toute commande réellement envoyée compte (payée ou non) —
    // sauf annulée : un client dont la seule commande a été annulée n'est
    // pas un client servi.
    if (o.created_by && o.status !== "cancelled")
      (recent ? cur.clients : cur.clientsPrev).add(o.created_by);
    orderAgg.set(o.restaurant_id, cur);
  }

  type RestoRow = {
    id: string;
    name: string;
    slug: string;
    city: string | null;
    owner_id: string;
    is_active: boolean | null;
    theme_locked: boolean | null;
    accent_color: string | null;
    logo_url: string | null;
    cover_url: string | null;
    theme: { primary?: string; secondary?: string; font?: string } | null;
    created_at: string;
    profiles: { full_name: string | null; email: string | null } | null;
  };

  // Mode et jeton de la table « En ligne », par restaurant.
  const modeByResto = new Map<string, boolean>();
  if (!modesRes.error)
    for (const m of (modesRes.data ?? []) as { id: string; menu_only: boolean | null }[])
      modeByResto.set(m.id, m.menu_only === true);

  const remoteByResto = new Map<string, string>();
  if (!tablesRes.error)
    for (const t of (tablesRes.data ?? []) as {
      restaurant_id: string;
      label: string;
      qr_token: string;
    }[])
      if (t.label === REMOTE_TABLE_LABEL) remoteByResto.set(t.restaurant_id, t.qr_token);

  return ((restosRes.data ?? []) as unknown as RestoRow[]).map((r) => ({
    id: r.id,
    name: r.name,
    slug: r.slug,
    city: r.city ?? "—",
    ownerId: r.owner_id,
    ownerName: r.profiles?.full_name ?? "—",
    ownerEmail: r.profiles?.email ?? "—",
    isActive: r.is_active !== false,
    themeLocked: r.theme_locked === true,
    primary: r.theme?.primary ?? r.accent_color ?? "#F4682E",
    secondary: r.theme?.secondary ?? "#F8964F",
    font: r.theme?.font ?? "Poppins",
    logoUrl: r.logo_url ?? "",
    coverUrl: r.cover_url ?? "",
    googleMapsUrl: linksByResto.get(r.id)?.google_maps_url ?? "",
    instagramUrl: linksByResto.get(r.id)?.instagram_url ?? "",
    facebookUrl: linksByResto.get(r.id)?.facebook_url ?? "",
    plan: subByResto.get(r.id)?.plan ?? null,
    subscriptionStatus: subByResto.get(r.id)?.status ?? null,
    tableCount: tableCount.get(r.id) ?? 0,
    orders30: orderAgg.get(r.id)?.orders ?? 0,
    ordersPrev30: orderAgg.get(r.id)?.ordersPrev ?? 0,
    clients30: orderAgg.get(r.id)?.clients.size ?? 0,
    clientsPrev30: orderAgg.get(r.id)?.clientsPrev.size ?? 0,
    revenue30: orderAgg.get(r.id)?.revenue ?? 0,
    menuOnly: modeByResto.get(r.id) === true,
    remoteToken: remoteByResto.get(r.id) ?? null,
    createdAt: new Date(r.created_at).toLocaleDateString("fr-FR", {
      day: "2-digit",
      month: "short",
      year: "numeric",
    }),
  }));
}

// ---------------------------------------------------------------------------
// Serveurs (vérification d'identité + vue d'ensemble)
// ---------------------------------------------------------------------------

export interface PlatformServer {
  id: string;
  code: string;
  name: string;
  email: string;
  avatar: string;
  years: number;
  verificationStatus: string;
  /** URL signées des pièces envoyées par le serveur (bucket privé id-cards). */
  idCardUrl: string | null;
  idCardBackUrl: string | null;
  selfieUrl: string | null;
  activeTeams: string[];
  /** Restaurants où il est ACTIF, par identifiant — le nom ne suffit pas pour
   *  pré-sélectionner un menu déroulant. */
  activeTeamIds: string[];
  createdAt: string;
}

export async function getAllServers(): Promise<PlatformServer[]> {
  const supabase = await createClient();

  const [serversRes, linksRes] = await Promise.all([
    supabase
      .from("servers")
      .select(
        "id, unique_server_id, years_experience, verification_status, id_card_url, id_card_back_url, selfie_url, created_at, profiles ( full_name, email, avatar_url )",
      )
      .order("created_at", { ascending: false }),
    supabase
      .from("server_restaurant_links")
      .select("server_id, restaurant_id, status, restaurants ( name )")
      .eq("status", "active"),
  ]);

  if (serversRes.error)
    throw new Error(`Chargement des serveurs impossible : ${serversRes.error.message}`);

  type LinkRow = {
    server_id: string;
    restaurant_id: string;
    restaurants: { name: string } | null;
  };
  const teams = new Map<string, string[]>();
  const teamIds = new Map<string, string[]>();
  for (const l of ((linksRes.data ?? []) as unknown as LinkRow[])) {
    const ids = teamIds.get(l.server_id) ?? [];
    ids.push(l.restaurant_id);
    teamIds.set(l.server_id, ids);
    if (!l.restaurants) continue;
    const list = teams.get(l.server_id) ?? [];
    list.push(l.restaurants.name);
    teams.set(l.server_id, list);
  }

  type ServerRow = {
    id: string;
    unique_server_id: string;
    years_experience: number;
    verification_status: string;
    id_card_url: string | null;
    id_card_back_url: string | null;
    selfie_url: string | null;
    created_at: string;
    profiles: { full_name: string | null; email: string | null; avatar_url: string | null } | null;
  };

  const rows = (serversRes.data ?? []) as unknown as ServerRow[];

  // URL signées des pièces d'identité (bucket privé — lisible par l'admin
  // seulement si la policy storage a pu être créée ; sinon on affiche "—").
  // Les 3 pièces (recto, verso, selfie) sont nécessaires pour trancher.
  const sign = async (path: string | null) => {
    if (!path) return null;
    const { data } = await supabase.storage.from("id-cards").createSignedUrl(path, 60 * 10);
    return data?.signedUrl ?? null;
  };
  const signed = await Promise.all(
    rows.map(async (s) => ({
      recto: await sign(s.id_card_url),
      verso: await sign(s.id_card_back_url),
      selfie: await sign(s.selfie_url),
    })),
  );

  return rows.map((s, i) => ({
    id: s.id,
    code: s.unique_server_id,
    name: s.profiles?.full_name ?? "Serveur",
    email: s.profiles?.email ?? "—",
    avatar: toWebp(s.profiles?.avatar_url ?? IMG.avatarMan),
    years: s.years_experience,
    verificationStatus: s.verification_status,
    idCardUrl: signed[i].recto,
    idCardBackUrl: signed[i].verso,
    selfieUrl: signed[i].selfie,
    activeTeams: teams.get(s.id) ?? [],
    activeTeamIds: teamIds.get(s.id) ?? [],
    createdAt: new Date(s.created_at).toLocaleDateString("fr-FR", {
      day: "2-digit",
      month: "short",
      year: "numeric",
    }),
  }));
}

// ---------------------------------------------------------------------------
// Abonnements
// ---------------------------------------------------------------------------

export interface PlatformSubscription {
  restaurantId: string;
  restaurantName: string;
  plan: string | null;
  status: string | null;
  price: number | null;
  periodEnd: string | null;
}

export async function getAllSubscriptions(): Promise<PlatformSubscription[]> {
  const supabase = await createClient();

  const [restosRes, subsRes] = await Promise.all([
    supabase.from("restaurants").select("id, name").order("name"),
    supabase.from("subscriptions").select("restaurant_id, plan, status, price_tnd, current_period_end"),
  ]);

  if (restosRes.error)
    throw new Error(`Chargement des abonnements impossible : ${restosRes.error.message}`);

  const subByResto = new Map((subsRes.data ?? []).map((s) => [s.restaurant_id, s]));

  return (restosRes.data ?? []).map((r) => {
    const sub = subByResto.get(r.id);
    return {
      restaurantId: r.id,
      restaurantName: r.name,
      plan: sub?.plan ?? null,
      status: sub?.status ?? null,
      price: sub ? Number(sub.price_tnd) : null,
      periodEnd: sub
        ? new Date(sub.current_period_end).toLocaleDateString("fr-FR", {
            day: "2-digit",
            month: "short",
            year: "numeric",
          })
        : null,
    };
  });
}

// ---------------------------------------------------------------------------
// Revenus plateforme (commission 2 % Guesto + abonnements + conversions)
// ---------------------------------------------------------------------------

export interface PlatformRevenues {
  totalCommission: number;
  totalSubscription: number;
  totalOther: number;
  byMonth: { month: string; commission: number; subscription: number }[];
  recent: { kind: string; amount: number; restaurant: string; date: string }[];
}

export async function getPlatformRevenues(): Promise<PlatformRevenues> {
  const supabase = await createClient();

  const { data, error } = await supabase
    .from("platform_revenues")
    .select("kind, amount, created_at, restaurants ( name )")
    .order("created_at", { ascending: false })
    .limit(500);

  if (error) throw new Error(`Chargement des revenus impossible : ${error.message}`);

  type RevRow = {
    kind: string;
    amount: number | string;
    created_at: string;
    restaurants: { name: string } | null;
  };
  const rows = (data ?? []) as unknown as RevRow[];

  // Agrégat par mois (6 derniers mois).
  const months: { key: string; month: string; commission: number; subscription: number }[] = [];
  for (let i = 5; i >= 0; i--) {
    const d = new Date();
    d.setDate(1);
    d.setMonth(d.getMonth() - i);
    months.push({
      key: `${d.getFullYear()}-${d.getMonth()}`,
      month: d.toLocaleDateString("fr-FR", { month: "short" }),
      commission: 0,
      subscription: 0,
    });
  }
  const byKey = new Map(months.map((m) => [m.key, m]));
  for (const r of rows) {
    const d = new Date(r.created_at);
    const m = byKey.get(`${d.getFullYear()}-${d.getMonth()}`);
    if (!m) continue;
    if (r.kind === "commission") m.commission += Number(r.amount);
    else if (r.kind === "subscription") m.subscription += Number(r.amount);
  }

  return {
    totalCommission: rows
      .filter((r) => r.kind === "commission")
      .reduce((s, r) => s + Number(r.amount), 0),
    totalSubscription: rows
      .filter((r) => r.kind === "subscription")
      .reduce((s, r) => s + Number(r.amount), 0),
    totalOther: rows
      .filter((r) => !["commission", "subscription"].includes(r.kind))
      .reduce((s, r) => s + Number(r.amount), 0),
    byMonth: months.map(({ month, commission, subscription }) => ({
      month,
      commission,
      subscription,
    })),
    recent: rows.slice(0, 25).map((r) => ({
      kind: r.kind,
      amount: Number(r.amount),
      restaurant: r.restaurants?.name ?? "—",
      date: new Date(r.created_at).toLocaleDateString("fr-FR", {
        day: "2-digit",
        month: "short",
      }),
    })),
  };
}

// ---------------------------------------------------------------------------
// Journal global (tous les restaurants confondus)
// ---------------------------------------------------------------------------

export interface GlobalLogEntry {
  /** ISO — trié du plus récent au plus ancien. */
  at: string;
  type: "order" | "payment" | "rating";
  /** Nom du restaurant concerné — le journal est transverse. */
  restaurant: string;
  label: string;
}

/** Mêmes libellés que le journal par restaurant (superadmin-actions). */
const LOG_STATUS_FR: Record<string, string> = {
  selection: "panier en cours",
  pending_confirmation: "envoyée",
  confirmed: "confirmée",
  preparing: "en préparation",
  served: "prête",
  paid: "payée",
  cancelled: "annulée",
};

/**
 * Journal d'activité de TOUTE la plateforme, agrégé à la demande depuis les
 * tables existantes (commandes, paiements, avis) — même principe que
 * `getRestaurantLog` (superadmin-actions), mais sans filtre restaurant et
 * paginé : on lit `limit + 1` lignes par source pour savoir s'il en reste
 * (le bouton « Afficher plus » ne s'affiche que dans ce cas).
 */
export async function getGlobalLog(
  limit: number,
  filters: {
    /** Restreindre à UN restaurant. */
    restaurantId?: string;
    /** Jour précis AAAA-MM-JJ (prime sur `days`). */
    day?: string;
    /** Période glissante en jours (1 = aujourd'hui approx., 7, 30…). */
    days?: number;
  } = {},
): Promise<{ entries: GlobalLogEntry[]; hasMore: boolean }> {
  const supabase = await createClient();
  const probe = limit + 1;

  // Bornes temporelles communes aux trois sources.
  let from: string | undefined;
  let to: string | undefined;
  if (filters.day && /^\d{4}-\d{2}-\d{2}$/.test(filters.day)) {
    const start = new Date(`${filters.day}T00:00:00`);
    from = start.toISOString();
    to = new Date(start.getTime() + 24 * 3600 * 1000).toISOString();
  } else if (filters.days) {
    from = new Date(Date.now() - filters.days * 24 * 3600 * 1000).toISOString();
  }

  let ordersQ = supabase
    .from("orders")
    .select("order_number, status, total_amount, created_at, tables(label), restaurants(name)");
  let paymentsQ = supabase
    .from("payments")
    .select("amount, provider, state, created_at, orders!inner(order_number, restaurants(name))");
  let ratingsQ = supabase
    .from("ratings")
    .select("rating, target, created_at, restaurants(name)");
  if (filters.restaurantId) {
    ordersQ = ordersQ.eq("restaurant_id", filters.restaurantId);
    paymentsQ = paymentsQ.eq("restaurant_id", filters.restaurantId);
    ratingsQ = ratingsQ.eq("restaurant_id", filters.restaurantId);
  }
  if (from) {
    ordersQ = ordersQ.gte("created_at", from);
    paymentsQ = paymentsQ.gte("created_at", from);
    ratingsQ = ratingsQ.gte("created_at", from);
  }
  if (to) {
    ordersQ = ordersQ.lt("created_at", to);
    paymentsQ = paymentsQ.lt("created_at", to);
    ratingsQ = ratingsQ.lt("created_at", to);
  }

  const [ordersRes, paymentsRes, ratingsRes] = await Promise.all([
    ordersQ.order("created_at", { ascending: false }).limit(probe),
    paymentsQ.order("created_at", { ascending: false }).limit(probe),
    ratingsQ.order("created_at", { ascending: false }).limit(probe),
  ]);

  if (ordersRes.error)
    throw new Error(`Chargement du journal impossible : ${ordersRes.error.message}`);

  const dt = (v: number) => `${Number(v).toLocaleString("fr-FR", { minimumFractionDigits: 3 })} DT`;
  const entries: GlobalLogEntry[] = [];

  type OrderRow = {
    order_number: number | null;
    status: string;
    total_amount: number | string;
    created_at: string;
    tables: { label: string } | null;
    restaurants: { name: string } | null;
  };
  for (const o of (ordersRes.data ?? []) as unknown as OrderRow[]) {
    entries.push({
      at: o.created_at,
      type: "order",
      restaurant: o.restaurants?.name ?? "—",
      label:
        `Commande #${o.order_number ?? "—"} · Table ${o.tables?.label ?? "?"} · ` +
        `${dt(Number(o.total_amount))} — ${LOG_STATUS_FR[o.status] ?? o.status}`,
    });
  }

  type PaymentRow = {
    amount: number | string;
    provider: string;
    state: string;
    created_at: string;
    orders: { order_number: number | null; restaurants: { name: string } | null } | null;
  };
  for (const p of (paymentsRes.data ?? []) as unknown as PaymentRow[]) {
    const state = p.state === "succeeded" ? "réussi" : p.state === "pending" ? "en attente" : p.state;
    entries.push({
      at: p.created_at,
      type: "payment",
      restaurant: p.orders?.restaurants?.name ?? "—",
      label: `Paiement ${p.provider} · ${dt(Number(p.amount))} — ${state} (commande #${p.orders?.order_number ?? "—"})`,
    });
  }

  type RatingRow = {
    rating: number | string;
    target: string;
    created_at: string;
    restaurants: { name: string } | null;
  };
  for (const r of (ratingsRes.data ?? []) as unknown as RatingRow[]) {
    entries.push({
      at: r.created_at,
      type: "rating",
      restaurant: r.restaurants?.name ?? "—",
      label: `Avis client · ${Number(r.rating)}★ (${r.target === "server" ? "service" : "restaurant"})`,
    });
  }

  entries.sort((a, b) => (a.at < b.at ? 1 : -1));
  return { entries: entries.slice(0, limit), hasMore: entries.length > limit };
}

/** Liste LÉGÈRE id + nom des restaurants — pour les filtres (journal). */
export async function getRestaurantOptions(): Promise<{ id: string; name: string }[]> {
  const supabase = await createClient();
  const { data } = await supabase.from("restaurants").select("id, name").order("name");
  return (data ?? []).map((r) => ({
    id: r.id as string,
    name: (r.name ?? "—") as string,
  }));
}
