"use server";

import { createClient } from "@/lib/supabase/server";
import { getLatestOrder } from "@/data/orders";

/**
 * Enregistre un paiement pour la commande courante (table `payments`).
 * Le paiement est créé à l'état `pending` — sa confirmation (`succeeded`)
 * relève du webhook Flouci/Konnect côté service_role, comme en production.
 * RLS : le client ne peut créer un paiement que sur sa propre commande.
 */

export type PaymentProvider = "flouci" | "konnect" | "click_to_pay" | "cash";

export type PaymentResult = { ok?: boolean; error?: string };

export async function recordPayment(provider: PaymentProvider, amount: number): Promise<PaymentResult> {
  if (amount <= 0) return { error: "Aucun montant à régler." };

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return { error: "Session requise pour payer." };

  const order = await getLatestOrder();
  if (!order) return { error: "Aucune commande à régler." };

  const { error } = await supabase.from("payments").insert({
    order_id: order.orderId,
    restaurant_id: order.restaurantId,
    client_id: user.id,
    provider,
    amount,
  });
  if (error) return { error: error.message };

  return { ok: true };
}
