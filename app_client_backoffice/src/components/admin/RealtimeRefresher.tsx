"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

/**
 * Écoute Supabase Realtime sur une ou plusieurs tables et rafraîchit la route
 * courante à chaque changement — les Server Components re-fetchent leurs
 * données. Posé sur les pages « live » du back-office (dashboard, tables,
 * commandes, serveurs).
 *
 * Débounce de 250 ms : une commande qui arrive émet UNE insertion `orders`
 * puis N insertions `order_items` — sans regroupement, la page se
 * rechargerait N+1 fois d'affilée.
 */
export default function RealtimeRefresher({
  table = "orders",
  tables,
}: {
  table?: string;
  /** Plusieurs tables sur un seul canal (prioritaire sur `table`). */
  tables?: string[];
}) {
  const router = useRouter();
  const watched = tables?.length ? tables : [table];
  // Clé stable pour l'effet (le tableau littéral changerait à chaque rendu).
  const key = watched.join(",");

  useEffect(() => {
    const supabase = createClient();
    let timer: ReturnType<typeof setTimeout> | null = null;

    const refresh = () => {
      if (timer) clearTimeout(timer);
      timer = setTimeout(() => router.refresh(), 250);
    };

    let channel = supabase.channel(`refresh-${key}`);
    for (const t of key.split(",")) {
      channel = channel.on(
        "postgres_changes",
        { event: "*", schema: "public", table: t },
        refresh,
      );
    }
    channel.subscribe();

    return () => {
      if (timer) clearTimeout(timer);
      supabase.removeChannel(channel);
    };
  }, [router, key]);

  return null;
}
