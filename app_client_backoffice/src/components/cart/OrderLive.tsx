"use client";

import { useEffect, useRef } from "react";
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
  // Une seule fois : la commande reste `paid`, et sans ce verrou chaque
  // événement suivant relancerait la navigation.
  const noteOuverte = useRef(false);

  useEffect(() => {
    if (!orderId) return;
    const supabase = createClient();
    let timer: ReturnType<typeof setTimeout> | null = null;

    /**
     * COMMANDE PAYÉE → l'écran de notation s'ouvre tout seul.
     *
     * Le parcours prévu passe par « Demander l'addition », qui mène le client
     * à la notation. Mais quand le serveur ou la caisse encaisse directement —
     * le client a payé en espèces sans rien demander à son téléphone — ce
     * chemin n'est jamais emprunté : l'écran restait sur un panier payé, et
     * l'avis n'était jamais demandé. C'est pourtant le seul moment où le
     * client est encore à table, l'addition réglée.
     *
     * `replace` et non `push` : revenir en arrière sur un panier déjà encaissé
     * n'a aucun sens.
     */
    const versNotation = (statut?: string | null) => {
      if (statut !== "paid" || noteOuverte.current) return;
      noteOuverte.current = true;
      router.replace("/notation");
    };

    const refresh = () => {
      if (timer) clearTimeout(timer);
      timer = setTimeout(() => router.refresh(), 250);
    };

    const channel = supabase
      .channel(`order-live-${orderId}`)
      .on(
        "postgres_changes",
        { event: "UPDATE", schema: "public", table: "orders", filter: `id=eq.${orderId}` },
        (payload) => {
          versNotation((payload.new as { status?: string } | null)?.status);
          refresh();
        },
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

    // ---- Vérification périodique (3 s), EN PLUS du temps réel ------------
    // Le websocket Realtime peut mourir sans événement d'erreur (réseau de
    // salle, téléphone en veille prolongée). Toutes les 3 secondes, une
    // requête LÉGÈRE relit l'empreinte de la commande (statut, paiement,
    // nombre d'articles) et ne déclenche le re-rendu QUE si elle a changé —
    // pas de rechargement aveugle en boucle.
    let fingerprint = "";
    let checking = false;
    const poll = setInterval(async () => {
      if (document.visibilityState !== "visible" || checking) return;
      checking = true;
      try {
        const { data } = await supabase
          .from("orders")
          .select("status, payment_status, order_items(id)")
          .eq("id", orderId)
          .maybeSingle();
        if (data) {
          // Le relevé sert AUSSI de filet pour la notation : si le websocket
          // est tombé au moment de l'encaissement, l'écran s'ouvrirait sinon
          // jamais.
          versNotation(data.status as string | null);
          const next = `${data.status}|${data.payment_status}|${(data.order_items as { id: string }[] | null)?.length ?? 0}`;
          if (fingerprint && next !== fingerprint) refresh();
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
      document.removeEventListener("visibilitychange", onVisible);
      void supabase.removeChannel(channel);
    };
  }, [orderId, router]);

  return null;
}
