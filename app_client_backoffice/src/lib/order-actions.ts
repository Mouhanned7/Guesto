"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { scannedRestaurantSlug, scannedTableLabel } from "@/lib/scan-context";

/**
 * Server Functions du cycle de commande côté client (App Client).
 *
 * Cycle respecté (jamais court-circuité) :
 *   selection → pending_confirmation → (le serveur en salle prend la main).
 *
 * Session : auth anonyme Supabase créée au premier ajout au panier
 * (signInAnonymously) — upgradée en compte Google avant paiement.
 * RLS : le client ne peut créer qu'une commande `selection` dont il est
 * `created_by`, et ne peut la modifier que jusqu'à `pending_confirmation`.
 */


export type ActionResult = { error?: string };
/** Résultat d'ajout : quantité totale de CE produit désormais dans le panier. */
export type AddResult = {
  error?: string;
  qty?: number;
  /** La commande était déjà confirmée : l'ajout attend la validation du
   *  serveur (item_status 'pending', patch supabase/ajouts-a-valider.sql). */
  pendingValidation?: boolean;
};

const ANON_DISABLED_MSG =
  "Connexion impossible : activez « Anonymous sign-ins » dans Supabase " +
  "(Dashboard → Authentication → Sign In / Providers).";

/** Session client courante, créée anonymement si besoin (scan QR = pas de compte). */
async function ensureClientUser(supabase: Awaited<ReturnType<typeof createClient>>) {
  // `getSession()` lit le COOKIE et ne touche le réseau que si le jeton a
  // expiré ; `getUser()` interroge Supabase Auth à chaque appel — 250 à 400 ms
  // ajoutés à chaque appui sur « + », avant même l'écriture.
  //
  // Aucune perte de garantie : cet identifiant ne sert qu'à cadrer la requête.
  // C'est la RLS qui autorise, à partir du JWT vérifié côté base — un cookie
  // falsifié fait échouer l'écriture, il ne la détourne pas.
  const {
    data: { session },
  } = await supabase.auth.getSession();
  const user = session?.user;
  if (user) return { userId: user.id, isAnonymous: user.is_anonymous === true };

  const { data, error } = await supabase.auth.signInAnonymously();
  if (error || !data.user) {
    return { error: error?.message.includes("disabled") ? ANON_DISABLED_MSG : error?.message ?? "Session impossible." };
  }
  return { userId: data.user.id, isAnonymous: true };
}

/**
 * Statuts d'une commande encore « vivante » pour le client, du plus récent au
 * plus avancé. Une commande `paid` est close, une `cancelled` abandonnée.
 */
const OPEN_STATUSES = [
  "selection",
  "pending_confirmation",
  "confirmed",
  "preparing",
  "served",
] as const;

/**
 * Commande EN COURS de ce client sur cette table, avec la ligne de CE produit
 * si elle existe déjà. Les deux informations sont ramenées en une seule
 * requête (jointure imbriquée) au lieu de deux allers-retours.
 *
 * On ne se limite pas à `selection` : si le client a déjà été servi mais n'a
 * pas payé et commande un café, celui-ci doit rejoindre LA MÊME addition. Une
 * nouvelle commande créerait une seconde note sur la même table.
 */
async function findOpenOrder(
  supabase: Awaited<ReturnType<typeof createClient>>,
  userId: string,
  restaurantId: string,
  tableId: string,
  productId: string,
  variant?: string,
) {
  const { data } = await supabase
    .from("orders")
    .select("id, status, order_items(id, qty, note)")
    .eq("created_by", userId)
    .eq("restaurant_id", restaurantId)
    .eq("table_id", tableId)
    .in("status", OPEN_STATUSES)
    .eq("order_items.product_id", productId)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  // Même produit, MÊME TYPE : un « Milkshake fraise » ne doit pas incrémenter
  // la ligne du « Milkshake chocolat ». Le type vit dans order_items.note.
  const lines = (data?.order_items as { id: string; qty: number; note: string | null }[] | null) ?? [];
  const wanted = variant?.trim() || null;
  return {
    orderId: data?.id as string | undefined,
    status: data?.status as string | undefined,
    line: lines.find((l) => (l.note?.trim() || null) === wanted),
  };
}

/**
 * Convive (`order_participants`) de CE client sur CETTE commande, créé au
 * besoin, et renvoie son id.
 *
 * Sans cette ligne, `order_items.participant_id` restait null et l'App Serveur
 * affichait tous les articles sous un « Client » générique : impossible de
 * savoir qui, autour de la table, a demandé quoi. `order_participants` est la
 * seule identité du client visible par le personnel — les profils clients ne
 * sont pas lisibles par les serveurs (RLS), et c'est voulu : on n'expose ici
 * qu'un nom d'affichage, jamais l'e-mail ni le compte.
 *
 * Sans compte (session anonyme), le convive s'appelle TOUJOURS
 * « client_anonyme ». Le prénom éventuellement saisi dans /profil n'est pas
 * repris : il n'est vérifié par rien, et l'afficher au serveur laisserait
 * croire à une identité établie.
 */
async function ensureParticipant(
  supabase: Awaited<ReturnType<typeof createClient>>,
  orderId: string,
  userId: string,
  isAnonymous: boolean,
): Promise<string | null> {
  const { data: existing } = await supabase
    .from("order_participants")
    .select("id")
    .eq("order_id", orderId)
    .eq("client_id", userId)
    .maybeSingle();
  if (existing?.id) return existing.id as string;

  let displayName = "client_anonyme";
  if (!isAnonymous) {
    const { data: profile } = await supabase
      .from("profiles")
      .select("full_name")
      .eq("id", userId)
      .maybeSingle();
    displayName = (profile?.full_name as string | null)?.trim() || "Client";
  }

  // Id généré ici : la policy de lecture ne voit pas la ligne insérée dans le
  // snapshot du même statement (même contrainte que pour `orders`).
  const participantId = crypto.randomUUID();
  const { error } = await supabase.from("order_participants").insert({
    id: participantId,
    order_id: orderId,
    client_id: userId,
    display_name: displayName,
    is_guest: isAnonymous,
  });
  // Un échec ici ne doit pas empêcher la commande : l'article partira sans
  // convive rattaché, exactement comme avant ce correctif.
  return error ? null : participantId;
}

/**
 * Restaurant + table du QR code. Le couple (slug, table) ne bouge pas pendant
 * un service, on le mémorise pour éviter 2 allers-retours Supabase (~600 ms
 * chacun) à chaque ajout au panier.
 *
 * ⚠️ Le cache est indexé PAR TABLE : le serveur Next sert simultanément
 * plusieurs clients assis à des tables différentes ; un cache unique ferait
 * atterrir leurs commandes sur la même table.
 */
const scopeCache = new Map<string, { restaurantId: string; tableId: string }>();

async function resolveRestaurantAndTable(supabase: Awaited<ReturnType<typeof createClient>>) {
  const [slug, tableLabel] = await Promise.all([
    scannedRestaurantSlug(),
    scannedTableLabel(),
  ]);
  const key = `${slug}|${tableLabel}`;
  const cached = scopeCache.get(key);
  if (cached) return cached;

  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id, tables!inner(id, label)")
    .eq("slug", slug)
    .eq("tables.label", tableLabel)
    .maybeSingle();
  if (!restaurant) return { error: `Restaurant « ${slug} » introuvable.` };

  const table = (restaurant.tables as { id: string; label: string }[] | null)?.[0];
  if (!table) return { error: `Table « ${tableLabel} » introuvable.` };

  const scope = { restaurantId: restaurant.id as string, tableId: table.id };
  scopeCache.set(key, scope);
  return scope;
}

/**
 * Ajoute un produit à la sélection de la table (crée session + commande si
 * besoin).
 *
 * `variant` : type choisi (parfum) — exclusif, sans effet sur le prix.
 * `supplements` : NOMS des suppléments cochés. Leur PRIX est relu ici, en
 * base — jamais pris du navigateur : un client outillé pourrait sinon
 * s'offrir le Nutella. Un nom inconnu du produit est simplement ignoré.
 */
export async function addToCart(
  productId: string,
  qty = 1,
  variant?: string,
  supplements?: string[],
): Promise<AddResult> {
  const supabase = await createClient();

  // Snapshot produit — le menu peut changer, la commande reste fidèle.
  // `supplements` d'abord, puis repli sans la colonne : le patch
  // product-supplements.sql peut ne pas avoir été joué.
  const fetchProduct = async () => {
    const full = await supabase
      .from("products")
      .select("id, name, price, image_url, supplements")
      .eq("id", productId)
      .single();
    if (!full.error) return full;
    return supabase.from("products").select("id, name, price, image_url").eq("id", productId).single();
  };

  // Ces trois lectures sont indépendantes → en parallèle (1 aller-retour au
  // lieu de 3). L'ajout au panier doit rester quasi instantané pour le client.
  const [session, scope, { data: product, error: productError }] = await Promise.all([
    ensureClientUser(supabase),
    resolveRestaurantAndTable(supabase),
    fetchProduct(),
  ]);

  if ("error" in session && session.error) return { error: session.error };
  const { userId, isAnonymous } = session as { userId: string; isAnonymous: boolean };

  if ("error" in scope && scope.error) return { error: scope.error };
  const { restaurantId, tableId } = scope as { restaurantId: string; tableId: string };

  if (productError || !product) return { error: "Produit introuvable." };

  // Suppléments retenus : intersection entre ce que le client a coché et ce
  // que LE PRODUIT propose réellement (nom + prix pris en base).
  const offered = (
    ((product as { supplements?: { name: string; price: number }[] | null }).supplements ?? [])
  ).filter((x) => x && typeof x.name === "string");
  const chosen = (supplements ?? [])
    .map((n) => offered.find((o) => o.name === n))
    .filter((o): o is { name: string; price: number } => !!o);
  const extraPrice = chosen.reduce((sum, o) => sum + (Number(o.price) || 0), 0);

  // La ligne du panier est identifiée par produit + note complète (type ET
  // suppléments) : « Crêpe + Nutella » et « Crêpe + Fromage » ne doivent pas
  // fusionner.
  const noteParts = [
    ...(variant?.trim() ? [variant.trim()] : []),
    ...chosen.map((o) => `+ ${o.name}`),
  ];
  const note = noteParts.length ? noteParts.join(", ") : undefined;

  let { orderId, status, line: existing } = await findOpenOrder(supabase, userId, restaurantId, tableId, productId, note);

  // Commande déjà partie en cuisine : on N'INCRÉMENTE PAS une ligne existante
  // (elle a déjà été préparée / servie). Le nouvel article est ajouté à part,
  // pour que la cuisine et le serveur voient bien une NOUVELLE demande.
  const alreadySent = status !== undefined && status !== "selection" && status !== "pending_confirmation";
  if (alreadySent) existing = undefined;

  if (!orderId) {
    // Pas de RETURNING ici : la policy de lecture (is_order_member) ne voit pas
    // la ligne dans le snapshot du même statement → id généré côté serveur.
    const newId = crypto.randomUUID();
    const { error: createError } = await supabase
      .from("orders")
      .insert({ id: newId, restaurant_id: restaurantId, table_id: tableId, created_by: userId, status: "selection" });
    if (createError) {
      return { error: `Création de la commande refusée : ${createError.message}` };
    }
    orderId = newId;
    existing = undefined; // commande neuve → aucune ligne à incrémenter
  }

  // Même produit déjà dans la sélection → incrémente la quantité.
  let newQty = qty;
  if (existing) {
    newQty = existing.qty + qty;
    const { error } = await supabase
      .from("order_items")
      .update({ qty: newQty })
      .eq("id", existing.id);
    if (error) return { error: error.message };
  } else {
    // Rattache l'article à SON convive : c'est ce qui permet à l'App Serveur
    // d'afficher « qui a demandé quoi » autour de la table.
    const participantId = await ensureParticipant(supabase, orderId, userId, isAnonymous);
    const { error } = await supabase.from("order_items").insert({
      order_id: orderId,
      product_id: product.id,
      participant_id: participantId,
      product_name: product.name,
      // Prix du produit + suppléments, FIGÉ au moment de l'ajout : les
      // triggers de total (unit_price × qty) n'ont rien à connaître des
      // suppléments.
      unit_price: Number(product.price) + extraPrice,
      image_url: product.image_url,
      qty,
      // Type et suppléments choisis — c'est ce que liront la cuisine,
      // l'app serveur et le back-office.
      note: note ?? null,
    });
    if (error) return { error: error.message };
  }

  revalidatePath("/panier");
  // Commande déjà confirmée : l'article inséré est marqué `pending` par le
  // trigger SQL — le serveur doit le valider avant qu'il rejoigne l'addition.
  return { qty: newQty, pendingValidation: alreadySent };
}

/**
 * « Appeler le serveur » : le client réclame sa présence à table.
 *
 * Utilisé après un paiement déclenché, quand le client attend la confirmation
 * de l'encaissement. Écrit une notification pour le serveur responsable (ou
 * tous les serveurs actifs) et pour le propriétaire — la même mécanique que
 * les alertes de commande, donc son + push compris.
 */
export async function callServer(orderId: string): Promise<ActionResult> {
  const supabase = await createClient();

  const { data: order } = await supabase
    .from("orders")
    .select("id, restaurant_id, table_id, server_id, order_number")
    .eq("id", orderId)
    .maybeSingle();
  if (!order) return { error: "Commande introuvable." };

  const { data: table } = await supabase
    .from("tables")
    .select("label")
    .eq("id", order.table_id)
    .maybeSingle();
  const label = (table?.label as string) ?? "?";

  // Destinataires : le serveur de la commande, sinon tous les serveurs actifs.
  const targets = new Set<string>();
  if (order.server_id) targets.add(order.server_id as string);
  else {
    const { data: links } = await supabase
      .from("server_restaurant_links")
      .select("server_id")
      .eq("restaurant_id", order.restaurant_id)
      .eq("status", "active");
    for (const l of links ?? []) targets.add(l.server_id as string);
  }
  // Et le back-office, qui suit la salle.
  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("owner_id")
    .eq("id", order.restaurant_id)
    .maybeSingle();
  if (restaurant?.owner_id) targets.add(restaurant.owner_id as string);

  if (!targets.size) return { error: "Aucun serveur disponible pour le moment." };

  const { error } = await supabase.from("notifications").insert(
    [...targets].map((profileId) => ({
      profile_id: profileId,
      kind: "order",
      title: `Table ${label} vous appelle`,
      body: `Le client de la table ${label} demande votre présence${
        order.order_number ? ` · commande #${order.order_number}` : ""
      }.`,
      meta: {
        order_id: order.id,
        table_id: order.table_id,
        kind: "call",
      },
    })),
  );
  if (error) return { error: error.message };

  return {};
}

/**
 * Le CLIENT annule sa commande — possible à toutes les étapes non encaissées.
 *
 * Une commande déjà partie en cuisine (`confirmed` / `preparing` / `served`)
 * représente une perte pour le restaurant : le trigger `notify_order_cancelled`
 * alerte immédiatement le serveur et le propriétaire, et `cancelled_by` garde
 * l'annulation imputable. La RLS refuse l'annulation d'une commande `paid`.
 */
export async function cancelOrder(orderId: string, reason?: string): Promise<ActionResult> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return { error: "Session expirée." };

  const { error } = await supabase
    .from("orders")
    .update({
      status: "cancelled",
      cancelled_by: user.id,
      cancel_reason: reason?.trim() || null,
    })
    .eq("id", orderId)
    .in("status", OPEN_STATUSES);

  if (error) {
    // La RLS et le trigger de transition renvoient des messages techniques :
    // le client n'a pas à les lire.
    return { error: "Annulation impossible — appelez votre serveur." };
  }

  // ---- Purge des paniers résiduels ---------------------------------------
  //
  // `getCart()` renvoie la commande OUVERTE la plus récente du client, sans
  // distinguer la table. Un client qui a laissé une sélection en cours lors
  // d'un passage précédent (autre table, visite d'hier) la voyait ressurgir
  // aussitôt son annulation confirmée : il annulait, et « sa » commande
  // réapparaissait avec d'autres plats.
  //
  // On ne touche QUE les `selection` : ce sont des paniers que personne n'a
  // encore vus. Une commande déjà envoyée ailleurs reste intacte — elle
  // appartient au service en cours d'une autre table.
  await supabase
    .from("orders")
    .update({
      status: "cancelled",
      cancelled_by: user.id,
      cancel_reason: "Panier abandonné",
    })
    .eq("created_by", user.id)
    .eq("status", "selection")
    .neq("id", orderId);

  revalidatePath("/panier");
  // Le menu porte le compteur du panier : sans ça, la pastille garde le
  // nombre d'articles d'une commande qui n'existe plus.
  revalidatePath("/menu");
  revalidatePath("/admin/tables");
  return {};
}

/** Modifie la quantité d'une ligne (0 → suppression). */
export async function setItemQty(itemId: string, qty: number): Promise<ActionResult> {
  const supabase = await createClient();
  const { error } =
    qty <= 0
      ? await supabase.from("order_items").delete().eq("id", itemId)
      : await supabase.from("order_items").update({ qty }).eq("id", itemId);
  if (error) return { error: error.message };
  revalidatePath("/panier");
  return {};
}

/** Retire une ligne de la sélection. */
export async function removeItem(itemId: string): Promise<ActionResult> {
  return setItemQty(itemId, 0);
}

/**
 * Envoie la sélection au serveur en salle : selection → pending_confirmation.
 * Le numéro de commande est attribué par trigger ; l'App Serveur la reçoit en
 * temps réel. Aucun envoi en cuisine sans confirmation manuelle du serveur.
 */
export async function submitSelection(orderId: string, note?: string): Promise<ActionResult> {
  const supabase = await createClient();
  // Le commentaire du client (« sans oignons », « allergie arachide »…) part
  // AVEC l'envoi : une seule écriture, et il est déjà là quand la notification
  // atteint le serveur. 500 caractères — de quoi expliquer, pas de quoi coller
  // un roman dans le ticket de cuisine.
  const trimmed = note?.trim().slice(0, 500);
  const { error } = await supabase
    .from("orders")
    .update({
      status: "pending_confirmation",
      submitted_at: new Date().toISOString(),
      ...(trimmed !== undefined ? { note: trimmed || null } : {}),
    })
    .eq("id", orderId)
    .eq("status", "selection");
  if (error) return { error: error.message };
  revalidatePath("/panier");
  revalidatePath("/admin/tables");
  return {};
}
