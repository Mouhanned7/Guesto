"use client";

import { useEffect, useRef, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { laCaisse, type EtatFile } from "@/lib/caisse";

/**
 * IMPRESSION AUTOMATIQUE des tickets, à la confirmation d'une commande.
 *
 * Monté une fois dans le layout du panel. Dans un navigateur ordinaire il ne
 * fait STRICTEMENT RIEN — `window.guestoCaisse` n'existe pas, on sort tout de
 * suite. C'est la caisse Windows qui imprime, elle seule sait le faire en
 * silence.
 *
 * ── Pourquoi la page écoute, et non la coque ───────────────────────────────
 * La coque n'a pas de session Supabase : la faire écouter imposerait de
 * stocker des identifiants sur le PC de caisse, exactement ce que
 * l'architecture évite. La page, elle, est déjà authentifiée.
 *
 * CONSÉQUENCE, et il faut la connaître : **si la fenêtre de la caisse est
 * fermée, rien ne s'imprime.** C'est acceptable pour un poste de caisse —
 * l'application reste ouverte tout le service, c'est sa raison d'être — et le
 * bandeau ci-dessous le rappelle quand la file n'avance plus.
 *
 * ── Un ticket par POSTE, et pas un de plus ─────────────────────────────────
 * La page ticket filtre elle-même sur les catégories de la station : on lui
 * passe `?station=<id>` et elle ne rend que ce qui concerne ce poste. Un poste
 * sans imprimante associée sur CE PC est ignoré — c'est un autre poste, ou un
 * écran de cuisine.
 */
export default function CaisseImpression({
  restaurantId,
  stations,
}: {
  restaurantId: string;
  /** Postes de type `printer` du restaurant. */
  stations: { id: string; name: string }[];
}) {
  const [file, setFile] = useState<EtatFile | null>(null);
  // Commandes déjà envoyées à l'impression pendant cette session de page.
  // Une commande confirmée reçoit d'AUTRES mises à jour ensuite (articles
  // ajoutés, total recalculé) : sans cette mémoire, chacune relancerait un
  // ticket. La clé anti-doublon de la file est la seconde barrière.
  const vues = useRef<Set<string>>(new Set());

  useEffect(() => {
    const caisse = laCaisse();
    if (!caisse || !restaurantId || stations.length === 0) return;

    let vivant = true;
    const supabase = createClient();

    const imprimerPour = async (orderId: string) => {
      if (vues.current.has(orderId)) return;
      vues.current.add(orderId);

      const cfg = await caisse.reglagesLire();
      const assoc = cfg.imprimantes ?? {};

      for (const s of stations) {
        const imprimante = assoc[s.id];
        // Poste sans imprimante SUR CE PC : c'est un autre poste, ou un écran
        // de cuisine. On passe, sans bruit.
        if (!imprimante) continue;

        await caisse.imprimer({
          url: `${window.location.origin}/admin/ticket/${orderId}?station=${s.id}&auto=1`,
          imprimante,
          copies: cfg.copies ?? 1,
          // `commande:station` — un même ticket demandé deux fois ne sort
          // qu'une fois tant qu'il est en file.
          cle: `${orderId}:${s.id}`,
        });
      }
    };

    const canal = supabase
      .channel(`caisse-impression-${restaurantId}`)
      .on(
        "postgres_changes",
        {
          event: "UPDATE",
          schema: "public",
          table: "orders",
          filter: `restaurant_id=eq.${restaurantId}`,
        },
        (payload) => {
          const row = payload.new as { id?: string; status?: string };
          if (row.id && row.status === "confirmed") void imprimerPour(row.id);
        },
      )
      .subscribe();

    // Filet de secours, même principe que la pop-up « commande confirmée » :
    // si le temps réel décroche (Wi-Fi qui saute, onglet en veille), les
    // tickets sortent quand même. `confirmed_at` borne la fenêtre — sans lui
    // on réimprimerait tout le service à chaque rechargement de page.
    const depuis = new Date().toISOString();
    const scrutation = setInterval(async () => {
      if (document.visibilityState !== "visible") return;
      const { data } = await supabase
        .from("orders")
        .select("id")
        .eq("restaurant_id", restaurantId)
        .eq("status", "confirmed")
        .gte("confirmed_at", depuis)
        .order("confirmed_at", { ascending: true })
        .limit(10);
      for (const o of data ?? []) void imprimerPour(o.id as string);
    }, 5000);

    const desabonner = caisse.surImpression((etat) => {
      if (vivant) setFile(etat);
    });

    return () => {
      vivant = false;
      clearInterval(scrutation);
      desabonner();
      void supabase.removeChannel(canal);
    };
  }, [restaurantId, stations]);

  // Rien à signaler : la file est vide, on n'occupe pas l'écran.
  if (!file || file.restants === 0) return null;

  return (
    <div
      role="status"
      style={{
        display: "flex",
        alignItems: "center",
        gap: 9,
        padding: "7px 13px",
        borderRadius: 11,
        background: file.erreur ? "#FDECEC" : "#FFF6EC",
        color: file.erreur ? "#B23B3B" : "#8A6A1F",
        font: "600 12px var(--font)",
        whiteSpace: "nowrap",
      }}
      title={file.erreur ?? undefined}
    >
      🖨️ {file.restants} ticket{file.restants > 1 ? "s" : ""} en attente
      {file.erreur ? " · imprimante injoignable" : ""}
    </div>
  );
}
