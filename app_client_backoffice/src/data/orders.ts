import { createClient } from "@/lib/supabase/server";
import { IMG } from "./images";

/**
 * Dernière commande du client courant (tous statuts sauf annulée), avec ses
 * lignes. Sert à la notation (numéro + plats réellement commandés) et au
 * paiement (commande à régler).
 */

export interface OrderDish {
  name: string;
  image: string;
}

export interface LatestOrder {
  orderId: string;
  orderNumber: number | null;
  restaurantId: string;
  total: number;
  status: string;
  dishes: OrderDish[];
}

export async function getLatestOrder(): Promise<LatestOrder | null> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return null;

  const { data: order } = await supabase
    .from("orders")
    .select("id, order_number, restaurant_id, total_amount, status")
    .eq("created_by", user.id)
    .neq("status", "cancelled")
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!order) return null;

  const { data: items } = await supabase
    .from("order_items")
    .select("product_name, image_url, qty")
    .eq("order_id", order.id)
    .order("created_at", { ascending: true });

  const dishes: OrderDish[] = (items ?? []).map((it) => ({
    name: it.product_name as string,
    image: (it.image_url as string) ?? IMG.food1,
  }));

  return {
    orderId: order.id as string,
    orderNumber: order.order_number as number | null,
    restaurantId: order.restaurant_id as string,
    total: Number(order.total_amount) || 0,
    status: order.status as string,
    dishes,
  };
}
