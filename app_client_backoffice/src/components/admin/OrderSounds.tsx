"use client";

import { useEffect, useRef } from "react";
import { createClient } from "@/lib/supabase/client";

/**
 * Sons du back-office : un son DISTINCT par étape du cycle de commande, joué
 * dès que l'événement arrive (Supabase Realtime), sur toutes les pages du
 * panel (monté dans le layout) :
 *
 *   pending_confirmation → commande_a_confirmer.mp3 (annonce parlée)
 *   confirmed            → en-cuisine.wav (trois notes montantes)
 *   preparing            → en-cuisine.wav
 *   served               → pret.mp3 (annonce parlée « commande prête »)
 *   demande de paiement  → appel_paiement.mp3 (le client appelle pour régler)
 *
 * Les annonces parlées sont les mêmes fichiers que dans l'App Serveur : une
 * salle où la caisse et les téléphones disent la même chose s'apprend en un
 * service. Les étapes intermédiaires gardent leur jingle court — les entendre
 * annoncées à voix haute toute la soirée serait épuisant.
 *
 * L'ÉTAT CONNU de chaque commande est mémorisé : les UPDATE qui ne changent
 * pas le statut (recalcul du total à chaque article, paiements…) ne sonnent
 * jamais. Un statut vu pour la première fois en UPDATE est mémorisé sans
 * sonner — au premier chargement, tout l'historique arriverait sinon d'un coup.
 *
 * Les navigateurs bloquent l'audio avant la première interaction : dans ce
 * cas la lecture échoue en silence, puis fonctionne dès le premier clic.
 */
const SOUND_BY_STATUS: Record<string, string> = {
  pending_confirmation: "/sounds/commande_a_confirmer.mp3",
  confirmed: "/sounds/en-cuisine.wav",
  preparing: "/sounds/en-cuisine.wav",
  served: "/sounds/pret.mp3",
};

/** Le client demande à régler (paiement `pending`) — quelqu'un doit y aller. */
const PAYMENT_SOUND = "/sounds/appel_paiement.mp3";

export default function OrderSounds({ restaurantId }: { restaurantId: string }) {
  // Dernier statut connu par commande — la table `orders` est mise à jour
  // bien plus souvent que son statut ne change.
  const lastStatus = useRef(new Map<string, string>());

  useEffect(() => {
    if (!restaurantId) return;
    const supabase = createClient();

    const play = (src: string) => {
      try {
        const audio = new Audio(src);
        audio.volume = 0.9;
        void audio.play().catch(() => {
          /* pas encore d'interaction utilisateur : lecture refusée, tant pis */
        });
      } catch {
        /* Audio indisponible */
      }
    };

    const onChange = (row: { id?: string; status?: string } | null, isInsert: boolean) => {
      const id = row?.id;
      const status = row?.status;
      if (!id || !status) return;
      const known = lastStatus.current.get(id);
      lastStatus.current.set(id, status);
      // INSERT : une commande naît en `selection` (panier) — silencieuse ;
      // si elle arrive directement en pending_confirmation, on sonne.
      // UPDATE : on ne sonne que sur un VRAI changement de statut déjà connu.
      const changed = isInsert ? status !== "selection" : known !== undefined && known !== status;
      if (!changed) return;
      const src = SOUND_BY_STATUS[status];
      if (src) play(src);
    };

    const channel = supabase
      .channel(`order-sounds-${restaurantId}`)
      .on(
        "postgres_changes",
        { event: "INSERT", schema: "public", table: "orders", filter: `restaurant_id=eq.${restaurantId}` },
        (p) => onChange(p.new as { id?: string; status?: string }, true),
      )
      .on(
        "postgres_changes",
        { event: "UPDATE", schema: "public", table: "orders", filter: `restaurant_id=eq.${restaurantId}` },
        (p) => onChange(p.new as { id?: string; status?: string }, false),
      )
      // Demande de règlement : elle n'apparaissait nulle part à la caisse tant
      // que le serveur ne l'avait pas relayée. `payments` n'a pas de
      // `restaurant_id` — le filtre se fait sur l'état de la ligne.
      .on(
        "postgres_changes",
        { event: "INSERT", schema: "public", table: "payments" },
        (p) => {
          const row = p.new as { state?: string } | null;
          if (row?.state === "pending") play(PAYMENT_SOUND);
        },
      )
      .subscribe();

    return () => {
      void supabase.removeChannel(channel);
    };
  }, [restaurantId]);

  return null;
}
