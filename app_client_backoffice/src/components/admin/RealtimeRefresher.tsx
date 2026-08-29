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

    // L'écho de NOTRE propre écriture : la Server Action révoque déjà la
    // route, son re-rendu arrive dans la réponse du POST. Rafraîchir en plus
    // rendrait la même page lourde deux fois, en concurrence sur la file de
    // transitions du routeur — c'est ce qui faisait durer le spinner.
    //
    // Fenêtre de 2,5 s et non le drapeau `data-busy` seul : celui-ci reste
    // levé jusqu'à 12 s (filet d'ActionProgress), ce qui figeait l'écran bien
    // après la fin du geste.
    const selfWrite = () => {
      if (document.body.dataset.busy !== "1") return false;
      return Date.now() - Number(document.body.dataset.busyAt ?? 0) < 2500;
    };

    const refresh = () => {
      if (selfWrite()) return;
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

    // ---- Vérification périodique (3 s), EN PLUS du temps réel -------------
    // Un websocket peut mourir sans événement d'erreur (veille de la tablette,
    // wifi du restaurant) : la caisse resterait figée alors que des commandes
    // arrivent. Toutes les 3 secondes, une requête LÉGÈRE relit l'empreinte
    // des 30 dernières commandes (id + statut + paiement — la RLS les borne au
    // restaurant de l'owner connecté) et ne rafraîchit QUE si elle a changé :
    // nouvelle commande, changement d'étape, encaissement.
    let fingerprint = "";
    let checking = false;
    const poll = setInterval(async () => {
      if (document.visibilityState !== "visible" || checking) return;
      checking = true;
      try {
        const { data } = await supabase
          .from("orders")
          .select("id, status, payment_status")
          .order("created_at", { ascending: false })
          .limit(30);
        if (data) {
          const next = data.map((o) => `${o.id}:${o.status}:${o.payment_status}`).join("|");
          // L'empreinte se met à jour SANS rafraîchir pendant la fenêtre de
          // l'action — le rendu de la Server Action apporte déjà l'état neuf.
          if (fingerprint && next !== fingerprint && !selfWrite()) refresh();
          fingerprint = next;
        }
      } catch {
        /* réseau momentanément absent : on retentera dans 3 s */
      } finally {
        checking = false;
      }
    }, 3000);

    return () => {
      if (timer) clearTimeout(timer);
      clearInterval(poll);
      supabase.removeChannel(channel);
    };
  }, [router, key]);

  return null;
}
