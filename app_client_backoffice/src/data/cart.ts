import { createClient } from "@/lib/supabase/server";
import { IMG } from "./images";

/**
 * Lecture du panier réel : la commande `selection` (éditable) ou
 * `pending_confirmation` (envoyée, en attente du serveur) du client courant.
 * Sans session ou sans commande active → null (panier vide).
 */

export type CartStatus = "selection" | "pending_confirmation";

export interface CartLine {
  id: string;
  slug: string | null;
  name: string;
  image: string;
  price: number;
  qty: number;
  options: string;
}

export interface Cart {
  orderId: string;
  status: CartStatus;
  orderNumber: number | null;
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
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return null;

  const { data: order } = await supabase
    .from("orders")
    .select("id, status, order_number")
    .eq("created_by", user.id)
    .in("status", ["selection", "pending_confirmation"])
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!order) return null;

  const { data: items } = await supabase
    .from("order_items")
    .select("id, product_name, unit_price, image_url, qty, note, product:products(slug, tagline)")
    .eq("order_id", order.id)
    .order("created_at", { ascending: true });

  return {
    orderId: order.id,
    status: order.status as CartStatus,
    orderNumber: order.order_number,
    lines: ((items ?? []) as unknown as CartItemRow[]).map((row) => ({
      id: row.id,
      slug: row.product?.slug ?? null,
      name: row.product_name,
      image: row.image_url ?? IMG.hero,
      price: Number(row.unit_price),
      qty: row.qty,
      options: row.note ?? row.product?.tagline ?? "Portion normale",
    })),
  };
}
