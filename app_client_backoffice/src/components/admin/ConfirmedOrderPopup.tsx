"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";
import { advanceOrder } from "@/lib/admin-actions";
// `@/lib/order-workflow` et NON `@/data/admin` : ce composant est CLIENT, et
// `data/admin` importe `next/headers` — l'y faire entrer casse tout le build.
import { FULL_WORKFLOW, nextManualStep, type OrderWorkflow } from "@/lib/order-workflow";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { IMG, toWebp } from "@/data/images";

/**
 * Pop-up « commande confirmée » : dès qu'un serveur confirme une commande en
 * salle, la caisse la voit s'ouvrir avec son détail complet, et trois issues —
 * la mettre en préparation tout de suite, ouvrir sa fiche, ou fermer.
 *
 * Monté une fois dans le layout du panel : actif sur toutes les pages.
 *
 * Aucun filtre sur « c'est moi qui viens de le faire » : le back-office ne
 * confirme JAMAIS une commande (`advanceOrder` n'accepte que preparing/served
 * — la confirmation en salle appartient au serveur). Un tel garde-fou ne
 * pouvait donc produire que des faux négatifs.
 *
 * Deux sources, pour que la caisse ne rate rien : l'événement Realtime, et un
 * relevé toutes les 5 s des commandes confirmées depuis l'ouverture de la page
 * — un websocket peut tomber sans prévenir (wifi de salle, veille de la
 * tablette).
 */
type PopupOrder = {
  id: string;
  number: number;
  table: string;
  note: string;
  total: number;
  items: { name: string; qty: number; price: number; note: string; image: string }[];
};

export default function ConfirmedOrderPopup({
  restaurantId,
  workflow = FULL_WORKFLOW,
}: {
  restaurantId: string;
  /**
   * Parcours du restaurant. Le bouton d'action ne peut PAS être « Mettre en
   * préparation » dans une maison qui a retiré cette étape : il proposerait un
   * geste qui n'existe plus chez elle. Il vise alors l'étape suivante encore
   * active — ou disparaît s'il ne reste que l'encaissement, que la caisse fait
   * depuis la fiche de la commande.
   */
  workflow?: OrderWorkflow;
}) {
  const router = useRouter();
  const [queue, setQueue] = useState<PopupOrder[]>([]);
  const [sending, setSending] = useState(false);
  const seen = useRef<Set<string>>(new Set());

  useEffect(() => {
    const supabase = createClient();

    const load = async (orderId: string) => {
      const { data } = await supabase
        .from("orders")
        .select(
          "id, order_number, total_amount, note, tables ( label ), order_items ( product_name, qty, unit_price, note, image_url )",
        )
        .eq("id", orderId)
        .maybeSingle();
      if (!data) return;
      type Row = {
        id: string;
        order_number: number | null;
        total_amount: number | string;
        note: string | null;
        tables: { label: string } | null;
        order_items: {
          product_name: string;
          qty: number;
          unit_price: number | string;
          note: string | null;
          image_url: string | null;
        }[];
      };
      const o = data as unknown as Row;
      setQueue((q) => [
        ...q,
        {
          id: o.id,
          number: o.order_number ?? 0,
          table: o.tables?.label ?? "—",
          note: o.note ?? "",
          total: Number(o.total_amount) || 0,
          items: (o.order_items ?? []).map((it) => ({
            name: it.product_name,
            qty: it.qty,
            price: Number(it.unit_price) || 0,
            note: it.note ?? "",
            image: toWebp(it.image_url ?? IMG.food1),
          })),
        },
      ]);
    };

    // Une commande confirmée reçoit d'AUTRES mises à jour ensuite (articles
    // ajoutés, total recalculé) : on ne s'ouvre qu'une fois par commande.
    const open = (id: string) => {
      if (seen.current.has(id)) return;
      seen.current.add(id);
      void load(id);
    };

    const channel = supabase
      .channel(`confirmed-popup-${restaurantId}`)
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
          if (row.id && row.status === "confirmed") open(row.id);
        },
      )
      .subscribe();

    // Filet de secours : les commandes confirmées DEPUIS l'ouverture de la
    // page. `confirmed_at` borne la fenêtre — sans lui on rouvrirait tout
    // l'historique du service à chaque chargement.
    const since = new Date().toISOString();
    const poll = setInterval(async () => {
      if (document.visibilityState !== "visible") return;
      const { data } = await supabase
        .from("orders")
        .select("id")
        .eq("restaurant_id", restaurantId)
        .eq("status", "confirmed")
        .gte("confirmed_at", since)
        .order("confirmed_at", { ascending: true })
        .limit(5);
      for (const o of data ?? []) open(o.id as string);
    }, 5000);

    return () => {
      clearInterval(poll);
      void supabase.removeChannel(channel);
    };
  }, [restaurantId]);

  // IL NE BLOQUE PLUS L'ÉCRAN.
  //
  // Le voile couvrait toute la fenêtre : viser la sidebar, un filtre ou un
  // bouton d'étape ne faisait que fermer le pop-up — il fallait cliquer deux
  // fois, et la caisse avait l'impression que le back-office ne répondait pas.
  //
  // Désormais le clic PASSE (le voile est décoratif, `pointerEvents: none`) et
  // l'écoute ci-dessous referme le pop-up au premier geste posé ailleurs :
  // navigation, formulaire, n'importe quel bouton hors de la boîte.
  useEffect(() => {
    if (!queue.length) return;

    const dehors = (e: Event) => {
      const cible = e.target as HTMLElement | null;
      // Un clic DANS la boîte lui appartient : ses propres boutons gèrent.
      if (cible?.closest?.("[data-confirmed-popup]")) return;
      setQueue((q) => q.slice(1));
    };

    // Capture, et sans `preventDefault` : on observe le geste, on ne le
    // confisque pas — le lien de la sidebar navigue, le formulaire part.
    document.addEventListener("click", dehors, true);
    document.addEventListener("submit", dehors, true);
    return () => {
      document.removeEventListener("click", dehors, true);
      document.removeEventListener("submit", dehors, true);
    };
  }, [queue.length]);

  const current = queue[0];
  if (!current) return null;

  const close = () => setQueue((q) => q.slice(1));

  // La commande vient d'être confirmée : quelle étape la caisse pose-t-elle
  // ensuite ? `null` = aucune, tout est retiré jusqu'au paiement.
  const etape = nextManualStep("confirmed", workflow);

  const toKitchen = async () => {
    if (sending || !etape) return;
    setSending(true);
    try {
      const fd = new FormData();
      fd.set("id", current.id);
      // L'étape VISÉE, pas « preparing » en dur : `advanceOrder` franchit
      // au passage celles que ce restaurant a retirées.
      fd.set("next", etape.to);
      await advanceOrder(fd);
      close();
      router.refresh();
    } catch {
      // La transition a pu être faite ailleurs entre-temps : on referme sans
      // bloquer la caisse, la page fraîche dira l'état réel.
      close();
      router.refresh();
    } finally {
      setSending(false);
    }
  };

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 120, display: "grid", placeItems: "center", padding: 18, pointerEvents: "none" }}>
      {/* Voile DÉCORATIF : il assombrit sans rien intercepter. Plus de
          `<button>` plein écran — c'est lui qui volait les clics destinés au
          back-office. */}
      <div aria-hidden style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.5)" }} />
      {/* `aria-modal` retiré : la boîte ne rend plus le reste inerte, l'annoncer
          aux lecteurs d'écran serait faux. */}
      <div
        role="dialog"
        data-confirmed-popup
        style={{ position: "relative", width: "min(440px, 100%)", maxHeight: "84vh", display: "flex", flexDirection: "column", background: "#fff", borderRadius: 18, boxShadow: "0 24px 60px rgba(23,19,28,.3)", overflow: "hidden", pointerEvents: "auto" }}
      >
        <div style={{ padding: "18px 20px 12px" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <span style={{ width: 10, height: 10, borderRadius: "50%", background: colors.success, flex: "none" }} />
            <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>
              Commande confirmée · Table {current.table}
            </div>
          </div>
          <button
            type="button"
            onClick={close}
            aria-label="Fermer"
            style={{ position: "absolute", top: 12, right: 12, width: 30, height: 30, borderRadius: 9, border: "none", cursor: "pointer", background: "#F5F3F1", color: "#5C5560", display: "flex", alignItems: "center", justifyContent: "center" }}
          >
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </button>
          <div style={{ font: "500 12.5px var(--font)", color: "#9A9299", marginTop: 3 }}>
            #{current.number} — le serveur vient de la confirmer en salle.
            {queue.length > 1 ? ` (+${queue.length - 1} en attente)` : ""}
          </div>
        </div>

        <div className="noscroll" style={{ padding: "0 20px", overflowY: "auto", flex: 1 }}>
          {current.note && (
            <div style={{ padding: "9px 12px", borderRadius: 11, background: "#FDF3E0", font: "500 12.5px/1.5 var(--font)", color: "#8A6A1F", marginBottom: 10 }}>
              💬 {current.note}
            </div>
          )}
          <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
            {current.items.map((it, i) => (
              <div key={i} style={{ display: "flex", alignItems: "center", gap: 10 }}>
                {/* La photo : en cuisine, on reconnaît un plat à son visuel
                    bien plus vite qu'à son intitulé. */}
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={it.image}
                  alt=""
                  loading="lazy"
                  decoding="async"
                  style={{ width: 40, height: 40, borderRadius: 10, objectFit: "cover", flex: "none", background: "#F0EDEA" }}
                />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ font: "600 13px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                    {it.qty} × {it.name}
                  </div>
                  {it.note && (
                    <div style={{ font: "500 11.5px var(--font)", color: "#9A9299", marginTop: 1 }}>{it.note}</div>
                  )}
                </div>
                <span style={{ font: "600 13px var(--font)", color: "#1A1520", flex: "none" }}>
                  {price(it.price * it.qty)}
                </span>
              </div>
            ))}
          </div>
          <div style={{ display: "flex", justifyContent: "space-between", font: "700 14px var(--font)", color: "#1A1520", borderTop: "1px solid #F0EDEA", marginTop: 10, padding: "10px 0 4px" }}>
            <span>Total</span>
            <span style={{ color: colors.brand }}>{price(current.total)}</span>
          </div>
        </div>

        <div style={{ display: "flex", gap: 10, padding: "14px 20px 18px" }}>
          <button
            onClick={close}
            style={{ flex: "none", height: 46, padding: "0 16px", borderRadius: 12, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 13px var(--font)", cursor: "pointer" }}
          >
            Fermer
          </button>
          <button
            onClick={() => {
              close();
              router.push(`/admin/commandes?commande=${current.id}`);
            }}
            style={{ flex: 1, height: 46, borderRadius: 12, border: "1px solid #E4DFDA", background: "#fff", color: "#1A1520", font: "700 13px var(--font)", cursor: "pointer" }}
          >
            Voir la commande
          </button>
          {etape && (
            <button
              onClick={toKitchen}
              disabled={sending}
              style={{ flex: 1.2, height: 46, borderRadius: 12, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)", cursor: sending ? "default" : "pointer", opacity: sending ? 0.6 : 1 }}
            >
              {sending ? "Envoi…" : etape.label}
            </button>
          )}
        </div>
      </div>
    </div>
  );
}
