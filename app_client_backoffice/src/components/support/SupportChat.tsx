"use client";

import { useActionState, useCallback, useEffect, useRef, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import {
  getSupportThread,
  sendAdminMessage,
  sendOwnerMessage,
  type SupportMessage,
  type SupportState,
} from "@/lib/support-actions";

/**
 * Chat interne ↔ équipe Guesto, côté back-office (owner) comme superadmin.
 * `side` désigne QUI regarde : ses propres messages sont à droite.
 *
 * Le fil vise un RESTAURANT (`restaurantId`) ou un SERVEUR (`serverId`,
 * patch support-chat-server.sql) — jamais les deux. Les nouveaux messages
 * arrivent en direct (Supabase Realtime sur `support_messages`).
 */
export default function SupportChat({
  restaurantId = "",
  serverId = "",
  side,
  height = 420,
}: {
  restaurantId?: string;
  serverId?: string;
  side: "owner" | "admin";
  height?: number;
}) {
  const accent = side === "admin" ? "#8A4FBE" : "#F4682E";
  // Libellé de l'interlocuteur non-Guesto sous les bulles.
  const peerLabel = serverId ? "Serveur" : "Restaurant";
  const [messages, setMessages] = useState<SupportMessage[] | null>(null);
  const [loadError, setLoadError] = useState<string | null>(null);
  const [draft, setDraft] = useState("");
  const listRef = useRef<HTMLDivElement>(null);

  const [state, formAction, pending] = useActionState<SupportState, FormData>(
    side === "admin" ? sendAdminMessage : sendOwnerMessage,
    {},
  );

  const load = useCallback(async () => {
    const res = await getSupportThread(restaurantId, serverId || undefined);
    if (res.error) setLoadError(res.error);
    else {
      setLoadError(null);
      setMessages(res.messages ?? []);
    }
  }, [restaurantId, serverId]);

  useEffect(() => {
    void load();
  }, [load]);

  // Envoi réussi : on vide le champ et on recharge le fil.
  useEffect(() => {
    if (state.ok) {
      setDraft("");
      void load();
    }
  }, [state.ok, load]);

  // Temps réel : un message écrit par l'autre partie apparaît immédiatement.
  useEffect(() => {
    const supabase = createClient();
    const channel = supabase
      .channel(`support-${serverId || restaurantId}`)
      .on(
        "postgres_changes",
        {
          event: "INSERT",
          schema: "public",
          table: "support_messages",
          filter: serverId
            ? `server_id=eq.${serverId}`
            : `restaurant_id=eq.${restaurantId}`,
        },
        () => void load(),
      )
      .subscribe();
    return () => {
      void supabase.removeChannel(channel);
    };
  }, [restaurantId, serverId, load]);

  // Toujours montrer le dernier message.
  useEffect(() => {
    const el = listRef.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [messages]);

  const time = (iso: string) =>
    new Date(iso).toLocaleString("fr-FR", {
      day: "2-digit",
      month: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
    });

  return (
    <div>
      <div
        ref={listRef}
        className="noscroll"
        style={{ height, overflowY: "auto", background: "#F9F7F5", borderRadius: 14, padding: 14, display: "flex", flexDirection: "column", gap: 10 }}
      >
        {loadError && (
          <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#D64545" }}>{loadError}</div>
        )}
        {!loadError && messages === null && (
          <div style={{ font: "500 12.5px var(--font)", color: "#9A9299" }}>Chargement…</div>
        )}
        {!loadError && messages !== null && messages.length === 0 && (
          <div style={{ margin: "auto", textAlign: "center", maxWidth: 300 }}>
            <div style={{ fontSize: 26 }}>💬</div>
            <div style={{ font: "600 13px var(--font)", color: "#5C5560", marginTop: 6 }}>
              {side === "admin"
                ? `Aucun message de ce ${serverId ? "serveur" : "restaurant"}`
                : "Démarrez la conversation"}
            </div>
            <div style={{ font: "400 12px/1.5 var(--font)", color: "#9A9299", marginTop: 4 }}>
              {side === "admin"
                ? `Vous pouvez écrire en premier — ${serverId ? "le serveur recevra" : "le propriétaire recevra"} une notification.`
                : "Posez votre question à l'équipe Guesto : identité, abonnement, incident…"}
            </div>
          </div>
        )}

        {(messages ?? []).map((m) => {
          const mine = side === "admin" ? m.fromGuesto : !m.fromGuesto;
          return (
            <div key={m.id} style={{ display: "flex", justifyContent: mine ? "flex-end" : "flex-start" }}>
              <div style={{ maxWidth: "78%" }}>
                <div
                  style={{
                    padding: "10px 13px",
                    borderRadius: 14,
                    background: mine ? accent : "#fff",
                    color: mine ? "#fff" : "#1A1520",
                    font: "500 13px/1.5 var(--font)",
                    boxShadow: mine ? "none" : "0 3px 10px rgba(23,19,28,.06)",
                    whiteSpace: "pre-wrap",
                    wordBreak: "break-word",
                  }}
                >
                  {m.body}
                </div>
                <div style={{ font: "500 10.5px var(--font)", color: "#9A9299", marginTop: 3, textAlign: mine ? "right" : "left" }}>
                  {m.fromGuesto ? "Équipe Guesto" : peerLabel} · {time(m.createdAt)}
                </div>
              </div>
            </div>
          );
        })}
      </div>

      <form action={formAction} style={{ display: "flex", gap: 10, marginTop: 12, alignItems: "flex-end" }}>
        {side === "admin" && !serverId && (
          <input type="hidden" name="restaurantId" value={restaurantId} />
        )}
        {side === "admin" && serverId && (
          <input type="hidden" name="serverId" value={serverId} />
        )}
        <textarea
          name="body"
          value={draft}
          onChange={(e) => setDraft(e.target.value)}
          placeholder="Écrivez votre message…"
          rows={2}
          maxLength={2000}
          style={{ flex: 1, minHeight: 46, borderRadius: 13, border: "1px solid #E4DFDA", padding: "11px 13px", font: "500 13px/1.5 var(--font)", color: "#1A1520", background: "#fff", outline: "none", resize: "vertical", boxSizing: "border-box" }}
        />
        <button
          type="submit"
          disabled={pending || !draft.trim()}
          style={{ flex: "none", height: 46, padding: "0 20px", borderRadius: 13, border: "none", cursor: pending || !draft.trim() ? "default" : "pointer", background: accent, color: "#fff", font: "700 13px var(--font)", opacity: pending || !draft.trim() ? 0.55 : 1 }}
        >
          {pending ? "Envoi…" : "Envoyer"}
        </button>
      </form>

      {state.error && <div role="alert" style={{ font: "500 12px var(--font)", color: "#D64545", marginTop: 8 }}>{state.error}</div>}
      {state.ok && <div style={{ font: "600 12px var(--font)", color: "#1F9D5B", marginTop: 8 }}>{state.ok}</div>}
    </div>
  );
}
