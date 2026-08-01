"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

/**
 * Suivi EN DIRECT de la commande du client (Supabase Realtime).
 *
 * Sans lui, le client devait recharger la page pour voir sa commande passer de
 * « envoyée » à « confirmée », « en préparation », « servie » puis « payée » —
 * l'écran restait figé sur l'étape du chargement initial.
 *
 * Filtré sur SA commande (`orders.id`) et sur ses lignes
 * (`order_items.order_id`) : aucun trafic inutile, et le serveur qui ajoute un
 * article à la table le fait apparaître aussitôt. Le rafraîchissement est
 * groupé (250 ms) — une commande confirmée émet plusieurs événements d'affilée.
 */
export default function OrderLive({ orderId }: { orderId: string | null }) {
  const router = useRouter();

  useEffect(() => {
    if (!orderId) return;
    const supabase = createClient();
    let timer: ReturnType<typeof setTimeout> | null = null;

    const refresh = () => {
      if (timer) clearTimeout(timer);
      timer = setTimeout(() => router.refresh(), 250);
    };

    const channel = supabase
      .channel(`order-live-${orderId}`)
      .on(
        "postgres_changes",
        { event: "UPDATE", schema: "public", table: "orders", filter: `id=eq.${orderId}` },
        refresh,
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "order_items", filter: `order_id=eq.${orderId}` },
        refresh,
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "payments", filter: `order_id=eq.${orderId}` },
        refresh,
      )
      .subscribe();

    // Filet de sécurité : un websocket tombé (veille du téléphone, tunnel,
    // wifi du restaurant) laisserait l'écran figé. Au retour sur l'onglet, on
    // resynchronise.
    const onVisible = () => {
      if (document.visibilityState === "visible") refresh();
    };
    document.addEventListener("visibilitychange", onVisible);

    return () => {
      if (timer) clearTimeout(timer);
      document.removeEventListener("visibilitychange", onVisible);
      void supabase.removeChannel(channel);
    };
  }, [orderId, router]);

  return null;
}
