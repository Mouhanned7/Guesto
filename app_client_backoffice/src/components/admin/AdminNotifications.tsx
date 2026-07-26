"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";
import { colors } from "@/lib/theme";
import { timeAgo } from "@/lib/format";
import { playOrderChime, playSoftBeep } from "@/lib/alert-sound";
import type { AdminNotification, NotifTableRef } from "@/data/admin-notifications";

/**
 * Cloche de notifications de la barre du haut.
 *
 * Source « froide » : la table `notifications` du propriétaire (chargée par le
 * layout et passée en `initial`). Source « chaude » : abonnement Supabase
 * Realtime — à chaque nouvelle commande (`orders`) et à chaque table libérée
 * (`tables`, réservée → libre) on prépend une notification vivante. Les
 * notifications insérées en base pour l'owner (pourboires, invitations…) sont
 * aussi captées en direct. Un clic marque comme lu et ouvre l'écran concerné.
 */
export default function AdminNotifications({
  ownerProfileId,
  restaurantId,
  initial,
  tables,
}: {
  ownerProfileId: string;
  restaurantId: string;
  initial: AdminNotification[];
  tables: NotifTableRef[];
}) {
  const router = useRouter();
  const [items, setItems] = useState<AdminNotification[]>(initial);
  const [open, setOpen] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);

  // État de référence pour les payloads Realtime (qui ne portent pas les labels
  // ni l'ancien état) : id table → label et id table → réservé.
  const labelRef = useRef<Map<string, string>>(new Map(tables.map((t) => [t.id, t.label])));
  const reservedRef = useRef<Map<string, boolean>>(new Map(tables.map((t) => [t.id, t.reserved])));
  // Anti-doublon (une commande peut déclencher plusieurs events).
  const seenRef = useRef<Set<string>>(new Set());

  const unread = items.filter((n) => !n.isRead).length;

  const prepend = (n: AdminNotification) =>
    setItems((prev) => [n, ...prev.filter((p) => p.id !== n.id)].slice(0, 40));

  useEffect(() => {
    const supabase = createClient();

    const handleOrder = (row: Record<string, unknown>) => {
      if (row.status !== "pending_confirmation") return;
      const id = String(row.id);
      const key = `order-${id}`;
      if (seenRef.current.has(key)) return;
      seenRef.current.add(key);
      const label = labelRef.current.get(String(row.table_id)) ?? "?";
      const num = row.order_number ? `#${row.order_number}` : "";
      // Alerte sonore : en salle, l'écran n'est pas regardé en permanence.
      playOrderChime();
      prepend({
        id: `live-${key}`,
        kind: "order",
        title: `Nouvelle commande — Table ${label}`,
        body: `Commande ${num} en attente de confirmation.`.replace("  ", " "),
        isRead: false,
        createdAt: new Date().toISOString(),
        href: `/admin/tables?commande=${id}`,
      });
    };

    const handleTable = (row: Record<string, unknown>) => {
      const id = String(row.id);
      if (row.label != null) labelRef.current.set(id, String(row.label));
      const now = !!row.is_reserved;
      const prev = reservedRef.current.get(id);
      reservedRef.current.set(id, now);
      if (prev === true && now === false) {
        const label = labelRef.current.get(id) ?? "?";
        prepend({
          id: `live-free-${id}-${Date.now()}`,
          kind: "system",
          title: `Table ${label} libérée`,
          body: "La table est de nouveau disponible.",
          isRead: false,
          createdAt: new Date().toISOString(),
          href: `/admin/tables?table=${id}`,
        });
      }
    };

    const handleDbNotif = (row: Record<string, unknown>) => {
      const id = String(row.id);
      const key = `db-${id}`;
      if (seenRef.current.has(key)) return;
      seenRef.current.add(key);
      const meta = (row.meta ?? {}) as Record<string, unknown>;
      const orderId = typeof meta.order_id === "string" ? meta.order_id : null;
      const kind = String(row.kind);
      const href = orderId
        ? `/admin/tables?commande=${orderId}`
        : kind === "invitation"
          ? "/admin/serveurs"
          : null;
      // Notification écrite en base (commande confirmée, encaissement…) :
      // carillon si elle concerne une commande, bip discret sinon.
      if (!row.is_read) {
        if (kind === "order") playOrderChime();
        else playSoftBeep();
      }
      prepend({
        id,
        kind,
        title: String(row.title ?? "Notification"),
        body: row.body ? String(row.body) : "",
        isRead: !!row.is_read,
        createdAt: typeof row.created_at === "string" ? row.created_at : new Date().toISOString(),
        href,
      });
    };

    const channel = supabase
      .channel("admin-topbar-notifs")
      .on(
        "postgres_changes",
        { event: "INSERT", schema: "public", table: "orders", filter: `restaurant_id=eq.${restaurantId}` },
        (payload) => handleOrder(payload.new as Record<string, unknown>),
      )
      .on(
        "postgres_changes",
        { event: "UPDATE", schema: "public", table: "orders", filter: `restaurant_id=eq.${restaurantId}` },
        (payload) => handleOrder(payload.new as Record<string, unknown>),
      )
      .on(
        "postgres_changes",
        { event: "UPDATE", schema: "public", table: "tables", filter: `restaurant_id=eq.${restaurantId}` },
        (payload) => handleTable(payload.new as Record<string, unknown>),
      )
      .on(
        "postgres_changes",
        { event: "INSERT", schema: "public", table: "notifications", filter: `profile_id=eq.${ownerProfileId}` },
        (payload) => handleDbNotif(payload.new as Record<string, unknown>),
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [restaurantId, ownerProfileId]);

  // Fermeture au clic extérieur / Échap.
  useEffect(() => {
    if (!open) return;
    const onDown = (e: MouseEvent) => {
      if (rootRef.current && !rootRef.current.contains(e.target as Node)) setOpen(false);
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", onDown);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onDown);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  const markRead = (id: string) => {
    setItems((prev) => prev.map((n) => (n.id === id ? { ...n, isRead: true } : n)));
    // Persistance best-effort pour les notifications réelles (RLS : owner peut
    // mettre à jour les siennes). Les notifications « live » ne sont pas en base.
    if (!id.startsWith("live-")) {
      createClient().from("notifications").update({ is_read: true }).eq("id", id).then(() => {});
    }
  };

  const markAllRead = () => {
    setItems((prev) => prev.map((n) => ({ ...n, isRead: true })));
    createClient()
      .from("notifications")
      .update({ is_read: true })
      .eq("profile_id", ownerProfileId)
      .eq("is_read", false)
      .then(() => {});
  };

  const onClickItem = (n: AdminNotification) => {
    markRead(n.id);
    setOpen(false);
    if (n.href) router.push(n.href);
  };

  return (
    <div ref={rootRef} style={{ position: "relative", flex: "none" }}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        aria-label={`Notifications${unread ? ` (${unread} non lues)` : ""}`}
        style={{
          position: "relative",
          width: 42,
          height: 42,
          borderRadius: 12,
          background: open ? "#FCEAE2" : "#F5F3F1",
          border: "none",
          cursor: "pointer",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
        }}
      >
        <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="1.9">
          <path d="M18 8a6 6 0 00-12 0c0 7-3 9-3 9h18s-3-2-3-9" />
          <path d="M13.7 21a2 2 0 01-3.4 0" />
        </svg>
        {unread > 0 && (
          <span
            style={{
              position: "absolute",
              top: 7,
              right: 8,
              minWidth: 16,
              height: 16,
              padding: "0 4px",
              borderRadius: 8,
              background: colors.brand,
              color: "#fff",
              font: "700 10px var(--font)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              border: "2px solid #fff",
              boxSizing: "content-box",
            }}
          >
            {unread > 9 ? "9+" : unread}
          </span>
        )}
      </button>

      {open && (
        <div
          style={{
            position: "absolute",
            top: "calc(100% + 8px)",
            right: 0,
            width: 360,
            maxHeight: 480,
            display: "flex",
            flexDirection: "column",
            background: "#fff",
            borderRadius: 16,
            border: "1px solid #ECE8E4",
            boxShadow: "0 22px 45px rgba(23,19,28,.16)",
            zIndex: 90,
            overflow: "hidden",
            fontFamily: "var(--font)",
          }}
        >
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 16px 10px" }}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>Notifications</div>
            {unread > 0 && (
              <button
                type="button"
                onClick={markAllRead}
                style={{ border: "none", background: "transparent", cursor: "pointer", font: "600 12px var(--font)", color: colors.brand, padding: 0 }}
              >
                Tout marquer comme lu
              </button>
            )}
          </div>

          <div className="noscroll" style={{ overflowY: "auto", padding: "0 8px 8px" }}>
            {items.length === 0 && (
              <div style={{ padding: "34px 16px", textAlign: "center" }}>
                <div style={{ font: "600 13px var(--font)", color: "#5C5560" }}>Aucune notification</div>
                <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 4 }}>
                  Les nouvelles commandes apparaîtront ici en temps réel.
                </div>
              </div>
            )}

            {items.map((n) => (
              <button
                key={n.id}
                type="button"
                onClick={() => onClickItem(n)}
                style={{
                  width: "100%",
                  textAlign: "left",
                  display: "flex",
                  gap: 11,
                  padding: "11px 10px",
                  borderRadius: 12,
                  border: "none",
                  cursor: "pointer",
                  background: n.isRead ? "transparent" : "#FCF4F0",
                }}
              >
                <KindDot kind={n.kind} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ font: "600 13px var(--font)", color: "#1A1520" }}>{n.title}</div>
                  {n.body && (
                    <div style={{ font: "500 12px/1.45 var(--font)", color: "#9A9299", marginTop: 2 }}>{n.body}</div>
                  )}
                  <div style={{ font: "500 11px var(--font)", color: "#B0A8AE", marginTop: 4 }}>{timeAgo(n.createdAt)}</div>
                </div>
                {!n.isRead && (
                  <span style={{ width: 8, height: 8, borderRadius: "50%", background: colors.brand, flex: "none", marginTop: 5 }} />
                )}
              </button>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

/** Pastille colorée par type de notification. */
function KindDot({ kind }: { kind: string }) {
  const map: Record<string, { bg: string; icon: string }> = {
    order: { bg: "#FCEAE2", icon: "🧾" },
    invitation: { bg: "#EEF3FD", icon: "✉️" },
    tip: { bg: "#FEF6E0", icon: "🎉" },
    rating: { bg: "#FFF7E0", icon: "⭐" },
    system: { bg: "#E9F6EE", icon: "🔔" },
  };
  const m = map[kind] ?? map.system;
  return (
    <span
      style={{
        width: 34,
        height: 34,
        borderRadius: 10,
        background: m.bg,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        flex: "none",
        fontSize: 16,
      }}
    >
      {m.icon}
    </span>
  );
}
