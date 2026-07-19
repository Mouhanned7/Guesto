"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";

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

const RESTAURANT_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";
const TABLE_LABEL_RAW = process.env.NEXT_PUBLIC_TABLE_LABEL ?? "T2";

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

/** Commande `selection` courante de ce client sur cette table (ou null). */
async function findSelection(
  supabase: Awaited<ReturnType<typeof createClient>>,
  userId: string,
  restaurantId: string,
  tableId: string,
) {
  const { data } = await supabase
    .from("orders")
    .select("id")
    .eq("created_by", userId)
    .eq("restaurant_id", restaurantId)
    .eq("table_id", tableId)
    .eq("status", "selection")
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  return data?.id as string | undefined;
}

async function resolveRestaurantAndTable(supabase: Awaited<ReturnType<typeof createClient>>) {
  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", RESTAURANT_SLUG)
    .single();
  if (!restaurant) return { error: `Restaurant « ${RESTAURANT_SLUG} » introuvable.` };

  const { data: table } = await supabase
    .from("tables")
    .select("id")
    .eq("restaurant_id", restaurant.id)
    .eq("label", TABLE_LABEL_RAW)
    .single();
  if (!table) return { error: `Table « ${TABLE_LABEL_RAW} » introuvable.` };

  return { restaurantId: restaurant.id as string, tableId: table.id as string };
}

/** Ajoute un produit à la sélection de la table (crée session + commande si besoin). */
export async function addToCart(productId: string, qty = 1): Promise<AddResult> {
  const supabase = await createClient();

  const session = await ensureClientUser(supabase);
  if ("error" in session && session.error) return { error: session.error };
  const userId = (session as { userId: string }).userId;

  const scope = await resolveRestaurantAndTable(supabase);
  if ("error" in scope && scope.error) return { error: scope.error };
  const { restaurantId, tableId } = scope as { restaurantId: string; tableId: string };

  // Snapshot produit — le menu peut changer, la commande reste fidèle.
  const { data: product, error: productError } = await supabase
    .from("products")
    .select("id, name, price, image_url")
    .eq("id", productId)
    .single();
  if (productError || !product) return { error: "Produit introuvable." };

  let orderId = await findSelection(supabase, userId, restaurantId, tableId);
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
  }

  // Même produit déjà dans la sélection → incrémente la quantité.
  const { data: existing } = await supabase
    .from("order_items")
    .select("id, qty")
    .eq("order_id", orderId)
    .eq("product_id", productId)
    .limit(1)
    .maybeSingle();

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
