import { createClient, getAuthUser } from "@/lib/supabase/server";
import { IMG, toWebp } from "./images";

export interface Visit {
  orderId: string;
  name: string;
  image: string;
  date: string;
  total: number;
  pts: number;
  /** "paid" = points crédités ; "served" = servie, paiement pas encore enregistré. */
  status: "served" | "paid";
}

type OrderRow = {
  id: string;
  status: "served" | "paid";
  total_amount: number | string;
  paid_at: string | null;
  served_at: string | null;
  created_at: string;
  order_items: { product_name: string; image_url: string | null }[];
};

const ORDER_SELECT =
  "id, status, total_amount, paid_at, served_at, created_at, order_items ( product_name, image_url )";

/**
 * Historique de visites du client connecté : ses commandes servies ou payées,
 * de la plus récente à la plus ancienne, avec les points crédités sur chacune.
 *
 * Deux rattachements possibles (RLS `is_order_member` couvre les deux) :
 *  - `orders.created_by` — cas nominal : le panier de l'app crée la commande
 *    avec le client comme créateur, sans ligne `order_participants` ;
 *  - `order_participants.client_id` — convive rattaché à la commande d'un autre.
 */
export async function getVisitHistory(): Promise<Visit[]> {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) return [];

  const [asCreator, asParticipant] = await Promise.all([
    supabase
      .from("orders")
      .select(ORDER_SELECT)
      .eq("created_by", user.id)
      .in("status", ["served", "paid"]),
    supabase
      .from("order_participants")
      .select(`orders!inner ( ${ORDER_SELECT} )`)
      .eq("client_id", user.id)
      .in("orders.status", ["served", "paid"]),
  ]);

  const byId = new Map<string, OrderRow>();
  for (const o of (asCreator.data ?? []) as unknown as OrderRow[]) byId.set(o.id, o);
  for (const r of (asParticipant.data ?? []) as unknown as { orders: OrderRow }[])
    byId.set(r.orders.id, r.orders);
  if (byId.size === 0) return [];

  const orders = [...byId.values()];

  const { data: points } = await supabase
    .from("points_transactions")
    .select("order_id, points")
    .eq("profile_id", user.id)
    .in(
      "order_id",
      orders.map((o) => o.id),
    );

  const ptsByOrder = new Map<string, number>();
  for (const p of points ?? [])
    if (p.order_id) ptsByOrder.set(p.order_id, (ptsByOrder.get(p.order_id) ?? 0) + p.points);

  const visitDate = (o: OrderRow) => o.paid_at ?? o.served_at ?? o.created_at;

  return orders
    .sort((a, b) => visitDate(b).localeCompare(visitDate(a)))
    .map((o) => ({
      orderId: o.id,
      name: o.order_items[0]?.product_name ?? "Commande",
      image: toWebp(o.order_items[0]?.image_url ?? IMG.food1),
      date:
        new Date(visitDate(o)).toLocaleDateString("fr-FR", {
          day: "numeric",
          month: "short",
          year: "numeric",
        }) + " · Sur place",
      total: Number(o.total_amount),
      pts: ptsByOrder.get(o.id) ?? 0,
      status: o.status,
    }));
}
