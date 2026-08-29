"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";
import { advanceOrder } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";

/**
 * Pop-up « commande confirmée » : dès qu'un serveur confirme une commande en
 * salle, la caisse la voit s'ouvrir avec son détail complet, et trois issues —
 * la mettre en préparation tout de suite, ouvrir sa fiche, ou fermer.
 *
 * Monté une fois dans le layout du panel : actif sur toutes les pages.
 * Écoute Realtime (UPDATE sur `orders`, bornée au restaurant) ; les
 * confirmations déclenchées par le back-office lui-même sont ignorées
 * (data-busy — ActionProgress) : l'owner vient de faire le geste, inutile de
 * lui répéter.
 */
type PopupOrder = {
  id: string;
  number: number;
  table: string;
  note: string;
  total: number;
  items: { name: string; qty: number; price: number; note: string }[];
};

export default function ConfirmedOrderPopup({ restaurantId }: { restaurantId: string }) {
  const router = useRouter();
  const [queue, setQueue] = useState<PopupOrder[]>([]);
  const [sending, setSending] = useState(false);
  const seen = useRef<Set<string>>(new Set());

  useEffect(() => {
    const supabase = createClient();

    const load = async (orderId: string) => {
      const { data } = await supabase
        .from("orders")
        .select("id, order_number, total_amount, note, tables ( label ), order_items ( product_name, qty, unit_price, note )")
        .eq("id", orderId)
        .maybeSingle();
      if (!data) return;
      type Row = {
        id: string;
        order_number: number | null;
        total_amount: number | string;
        note: string | null;
        tables: { label: string } | null;
        order_items: { product_name: string; qty: number; unit_price: number | string; note: string | null }[];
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
          })),
        },
      ]);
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
          if (!row.id || row.status !== "confirmed") return;
          // Une commande confirmée peut recevoir d'autres updates (ajout
          // d'articles, total…) : on ne s'ouvre qu'une fois par commande.
          if (seen.current.has(row.id)) return;
          seen.current.add(row.id);
          // Confirmée DEPUIS le back-office (action en vol) : pas de pop-up,
          // l'owner vient de faire le geste lui-même.
          if (document.body.dataset.busy === "1") return;
          void load(row.id);
        },
      )
      .subscribe();

    return () => {
      void supabase.removeChannel(channel);
    };
  }, [restaurantId]);

  const current = queue[0];
  if (!current) return null;

  const close = () => setQueue((q) => q.slice(1));

  const toKitchen = async () => {
    if (sending) return;
    setSending(true);
    try {
      const fd = new FormData();
      fd.set("id", current.id);
      fd.set("next", "preparing");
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
    <div style={{ position: "fixed", inset: 0, zIndex: 120, display: "grid", placeItems: "center", padding: 18 }}>
      <button aria-label="Fermer" onClick={close} style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.5)", border: "none", cursor: "default" }} />
      <div role="dialog" aria-modal style={{ position: "relative", width: "min(440px, 100%)", maxHeight: "84vh", display: "flex", flexDirection: "column", background: "#fff", borderRadius: 18, boxShadow: "0 24px 60px rgba(23,19,28,.3)", overflow: "hidden" }}>
        <div style={{ padding: "18px 20px 12px" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <span style={{ width: 10, height: 10, borderRadius: "50%", background: colors.success, flex: "none" }} />
            <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>
              Commande confirmée · Table {current.table}
            </div>
          </div>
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
          <div style={{ display: "flex", flexDirection: "column", gap: 6 }}>
            {current.items.map((it, i) => (
              <div key={i} style={{ display: "flex", gap: 8, font: "500 13px var(--font)", color: "#5C5560" }}>
                <span style={{ flex: 1, minWidth: 0 }}>
                  {it.qty} × {it.name}
                  {it.note ? ` (${it.note})` : ""}
                </span>
                <span style={{ color: "#1A1520", fontWeight: 600 }}>{price(it.price * it.qty)}</span>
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
          <button
            onClick={toKitchen}
            disabled={sending}
            style={{ flex: 1.2, height: 46, borderRadius: 12, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)", cursor: sending ? "default" : "pointer", opacity: sending ? 0.6 : 1 }}
          >
            {sending ? "Envoi…" : "Mettre en préparation"}
          </button>
        </div>
      </div>
    </div>
  );
}
