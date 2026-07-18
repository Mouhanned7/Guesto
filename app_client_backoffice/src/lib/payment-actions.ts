"use server";

import { createClient } from "@/lib/supabase/server";
import { getLatestOrder } from "@/data/orders";

/**
 * Enregistre le règlement de la commande courante.
 * - `points` : débit réel du solde de fidélité via la RPC `pay_with_points`
 *   (voir supabase/points-payment.sql) — contrôle du solde côté serveur,
 *   paiement `succeeded` et commande marquée payée, le tout atomique.
 * - `cash` : ligne `payments` à l'état `pending`, encaissée au comptoir.
 * RLS : le client ne peut créer un paiement que sur sa propre commande.
 */

export type PaymentProvider = "points" | "cash";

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

  if (provider === "points") {
    const { data, error } = await supabase.rpc("pay_with_points", {
      p_order: order.orderId,
      p_amount: amount,
    });
    if (error) {
      if (error.message.includes("pay_with_points"))
        return { error: "Paiement en points non activé — exécutez supabase/points-payment.sql dans Supabase." };
      return { error: error.message };
    }
    if (data?.error === "insufficient")
      return {
        error: `Points insuffisants : ${Number(data.needed).toLocaleString("fr-FR")} pts requis, solde ${Number(data.balance).toLocaleString("fr-FR")} pts.`,
      };
    if (data?.error === "not_authenticated")
      return { error: "Connectez-vous pour payer avec vos points." };
    if (data?.error) return { error: `Paiement impossible (${data.error}).` };
    return { ok: true };
  }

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
