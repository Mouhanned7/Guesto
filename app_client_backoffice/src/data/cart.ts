import { createClient, getAuthUser } from "@/lib/supabase/server";
import { IMG, toWebp } from "./images";

/**
 * Lecture du panier / de la commande ACTIVE du client.
 *
 * Couvre tout le cycle tant que la commande n'est pas payée :
 *   selection            → panier éditable
 *   pending_confirmation → envoyée, le serveur arrive confirmer
 *   confirmed            → validée en salle, part en cuisine
 *   preparing            → en cuisine
 *   served               → servie ← SEUL moment où le paiement s'ouvre
 *
 * (`paid` clôt la commande : elle bascule dans l'historique, le panier
 * redevient vide.) Sans ce suivi complet, le client perdait la visibilité de
 * sa commande dès la confirmation du serveur.
 */

export type CartStatus =
  | "selection"
  | "pending_confirmation"
  | "confirmed"
  | "preparing"
  | "served";

export interface CartLine {
  id: string;
  slug: string | null;
  name: string;
  image: string;
  price: number;
  qty: number;
  options: string;
  /** État d'un ajout fait APRÈS confirmation (patch ajouts-a-valider.sql) :
   *  pending = attend la validation du serveur, rejected = refusé (motif
   *  transmis par notification). accepted pour tous les articles normaux. */
  itemStatus: "accepted" | "pending" | "rejected";
}

export interface Cart {
  orderId: string;
  status: CartStatus;
  orderNumber: number | null;
  /** unpaid / partial / paid — `paid` = réglé, en attente de clôture serveur. */
  paymentStatus: string;
  /** Un règlement en espèces a été demandé : le serveur vient encaisser. */
  hasPendingPayment: boolean;
  lines: CartLine[];
}

type CartItemRow = {
  id: string;
  product_name: string;
  unit_price: number | string;
  image_url: string | null;
  qty: number;
  note: string | null;
  product: { slug: string; tagline: string | null } | null;
};

export async function getCart(): Promise<Cart | null> {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) return null;

  const { data: order } = await supabase
    .from("orders")
    .select("id, status, order_number, payment_status")
    .eq("created_by", user.id)
    .in("status", [
      "selection",
      "pending_confirmation",
      "confirmed",
      "preparing",
      "served",
    ])
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!order) return null;

  const [{ data: items }, { data: pendingPayment }, statusById] = await Promise.all([
    supabase
      .from("order_items")
      .select("id, product_name, unit_price, image_url, qty, note, product:products(slug, tagline)")
      .eq("order_id", order.id)
      .order("created_at", { ascending: true }),
    // Espèces demandées, pas encore encaissées par le serveur.
    supabase
      .from("payments")
      .select("id")
      .eq("order_id", order.id)
      .eq("state", "pending")
      .limit(1)
      .maybeSingle(),
    // Lecture DÉFENSIVE de item_status (patch supabase/ajouts-a-valider.sql) :
    // requête séparée pour que le panier fonctionne aussi AVANT le patch —
    // tous les articles passent alors pour « accepted ».
    supabase
      .from("order_items")
      .select("id, item_status")
      .eq("order_id", order.id)
      .then(({ data, error }) => {
        const map = new Map<string, string>();
        if (!error && data)
          for (const r of data as { id: string; item_status: string | null }[])
            if (r.item_status) map.set(r.id, r.item_status);
        return map;
      }),
  ]);

  return {
    orderId: order.id,
    status: order.status as CartStatus,
    orderNumber: order.order_number,
    paymentStatus: (order.payment_status as string) ?? "unpaid",
    hasPendingPayment: !!pendingPayment,
    lines: ((items ?? []) as unknown as CartItemRow[]).map((row) => ({
      id: row.id,
      slug: row.product?.slug ?? null,
      name: row.product_name,
      image: toWebp(row.image_url ?? IMG.hero),
      price: Number(row.unit_price),
      qty: row.qty,
      options: row.note ?? row.product?.tagline ?? "Portion normale",
      itemStatus: (statusById.get(row.id) ?? "accepted") as CartLine["itemStatus"],
    })),
  };
}
