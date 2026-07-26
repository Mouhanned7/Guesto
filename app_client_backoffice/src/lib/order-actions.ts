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
export type AddResult = { error?: string; qty?: number };

const ANON_DISABLED_MSG =
  "Connexion impossible : activez « Anonymous sign-ins » dans Supabase " +
  "(Dashboard → Authentication → Sign In / Providers).";

/** Session client courante, créée anonymement si besoin (scan QR = pas de compte). */
async function ensureClientUser(supabase: Awaited<ReturnType<typeof createClient>>) {
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (user) return { userId: user.id };

  const { data, error } = await supabase.auth.signInAnonymously();
  if (error || !data.user) {
    return { error: error?.message.includes("disabled") ? ANON_DISABLED_MSG : error?.message ?? "Session impossible." };
  }
  return { userId: data.user.id };
}

/**
 * Commande `selection` courante de ce client sur cette table, avec la ligne
 * de CE produit si elle existe déjà. Les deux informations sont ramenées en
 * une seule requête (jointure imbriquée) au lieu de deux allers-retours.
 */
async function findSelection(
  supabase: Awaited<ReturnType<typeof createClient>>,
  userId: string,
  restaurantId: string,
  tableId: string,
  productId: string,
) {
  const { data } = await supabase
    .from("orders")
    .select("id, order_items(id, qty)")
    .eq("created_by", userId)
    .eq("restaurant_id", restaurantId)
    .eq("table_id", tableId)
    .eq("status", "selection")
    .eq("order_items.product_id", productId)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  return {
    orderId: data?.id as string | undefined,
    line: (data?.order_items as { id: string; qty: number }[] | null)?.[0],
  };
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

/** Ajoute un produit à la sélection de la table (crée session + commande si besoin). */
export async function addToCart(productId: string, qty = 1): Promise<AddResult> {
  const supabase = await createClient();

  // Ces trois lectures sont indépendantes → en parallèle (1 aller-retour au
  // lieu de 3). L'ajout au panier doit rester quasi instantané pour le client.
  const [session, scope, { data: product, error: productError }] = await Promise.all([
    ensureClientUser(supabase),
    resolveRestaurantAndTable(supabase),
    // Snapshot produit — le menu peut changer, la commande reste fidèle.
    supabase.from("products").select("id, name, price, image_url").eq("id", productId).single(),
  ]);

  if ("error" in session && session.error) return { error: session.error };
  const userId = (session as { userId: string }).userId;

  if ("error" in scope && scope.error) return { error: scope.error };
  const { restaurantId, tableId } = scope as { restaurantId: string; tableId: string };

  if (productError || !product) return { error: "Produit introuvable." };

  let { orderId, line: existing } = await findSelection(supabase, userId, restaurantId, tableId, productId);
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
    const { error } = await supabase.from("order_items").insert({
      order_id: orderId,
      product_id: product.id,
      product_name: product.name,
      unit_price: product.price,
      image_url: product.image_url,
      qty,
    });
    if (error) return { error: error.message };
  }

  revalidatePath("/panier");
  return { qty: newQty };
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
export async function submitSelection(orderId: string): Promise<ActionResult> {
  const supabase = await createClient();
  const { error } = await supabase
    .from("orders")
    .update({ status: "pending_confirmation", submitted_at: new Date().toISOString() })
    .eq("id", orderId)
    .eq("status", "selection");
  if (error) return { error: error.message };
  revalidatePath("/panier");
  revalidatePath("/admin/tables");
  return {};
}
