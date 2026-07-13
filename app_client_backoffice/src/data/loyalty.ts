import { createClient } from "@/lib/supabase/server";
import { IMG } from "./images";

export interface Visit {
  orderId: string;
  name: string;
  image: string;
  date: string;
  total: number;
  pts: number;
}

/**
 * Historique de visites du client connecté : ses commandes payées
 * (via order_participants) + les points crédités sur chacune.
 */
export async function getVisitHistory(): Promise<Visit[]> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return [];

  const { data, error } = await supabase
    .from("order_participants")
    .select(
      `orders!inner ( id, status, total_amount, paid_at,
        order_items ( product_name, image_url ) )`,
    )
    .eq("client_id", user.id)
    .eq("orders.status", "paid");

  if (error || !data?.length) return [];

  type Row = {
    orders: {
      id: string;
      total_amount: number | string;
      paid_at: string | null;
      order_items: { product_name: string; image_url: string | null }[];
    };
  };
  const orders = (data as unknown as Row[]).map((r) => r.orders);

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

  return orders
    .sort((a, b) => (b.paid_at ?? "").localeCompare(a.paid_at ?? ""))
    .map((o) => ({
      orderId: o.id,
      name: o.order_items[0]?.product_name ?? "Commande",
      image: o.order_items[0]?.image_url ?? IMG.food1,
      date: o.paid_at
        ? new Date(o.paid_at).toLocaleDateString("fr-FR", {
            day: "numeric",
            month: "short",
            year: "numeric",
          }) + " · Sur place"
        : "Sur place",
      total: Number(o.total_amount),
      pts: ptsByOrder.get(o.id) ?? 0,
    }));
}
