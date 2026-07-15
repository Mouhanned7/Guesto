"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

/**
 * Écoute Supabase Realtime sur une table et rafraîchit la route courante à
 * chaque changement — les Server Components re-fetchent leurs données.
 * Posé sur les pages "live" du back-office (commandes, tables, dashboard).
 */
export default function RealtimeRefresher({ table = "orders" }: { table?: string }) {
  const router = useRouter();

  useEffect(() => {
    const supabase = createClient();
    const channel = supabase
      .channel(`refresh-${table}`)
      .on("postgres_changes", { event: "*", schema: "public", table }, () => {
        router.refresh();
      })
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [router, table]);

  return null;
}
