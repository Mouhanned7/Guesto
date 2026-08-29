"use client";

import { useEffect, useRef, useState, useTransition } from "react";
import { createClient } from "@/lib/supabase/client";
import { sendMessage, type ChatAudience, type SendResult } from "@/lib/chat-actions";
import { colors } from "@/lib/theme";
import type { ChatMessage } from "@/data/messages";
import { uid } from "@/lib/uid";

const now = () => new Date().toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });
const fmt = (iso: string) => new Date(iso).toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });

/**
 * Fil de chat interactif : liste des bulles, envoi réel (chat-actions) et
 * réception en direct (Supabase Realtime sur chat_messages du thread).
 * Les messages envoyés s'affichent optimistiquement ; les réponses arrivent
 * via Realtime sans recharger la page.
 */
export default function ChatThread({
  initialMessages,
  initialThreadId,
  audience = "server",
}: {
  initialMessages: ChatMessage[];
  initialThreadId: string | null;
  /** À qui s'adresse ce fil : le serveur de la table, ou la direction. */
  audience?: ChatAudience;
}) {
  const [messages, setMessages] = useState<ChatMessage[]>(initialMessages);
  const [threadId, setThreadId] = useState<string | null>(initialThreadId);
  const [input, setInput] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [pending, start] = useTransition();
  const scrollRef = useRef<HTMLDivElement>(null);

  // Auto-scroll vers le dernier message.
  useEffect(() => {
    scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: "smooth" });
  }, [messages]);

  // Abonnement Realtime aux nouveaux messages du thread (réponses entrantes).
  useEffect(() => {
    if (!threadId) return;
    const supabase = createClient();
    let cancelled = false;
    let channel: ReturnType<typeof supabase.channel> | null = null;

    (async () => {
      const {
        data: { user },
      } = await supabase.auth.getUser();
      if (cancelled) return;
      const myId = user?.id;

      channel = supabase
        .channel(`chat-${threadId}`)
        .on(
          "postgres_changes",
          { event: "INSERT", schema: "public", table: "chat_messages", filter: `thread_id=eq.${threadId}` },
          (payload) => {
            const row = payload.new as { id: string; sender_id: string; body: string; created_at: string };
            if (row.sender_id === myId) return; // mes messages : déjà affichés
            setMessages((prev) =>
              prev.some((m) => m.id === row.id)
                ? prev
                : [...prev, { id: row.id, mine: false, body: row.body, time: fmt(row.created_at) }],
            );
          },
        )
        .subscribe();
    })();

    return () => {
      cancelled = true;
      if (channel) supabase.removeChannel(channel);
    };
  }, [threadId]);

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    const text = input.trim();
    if (!text || pending) return;

    // `crypto.randomUUID` n'existe pas hors contexte sécurisé (l'app
    // ouverte sur l'IP du réseau local, en http) — cf. lib/uid.
    const tempId = uid();
    setMessages((prev) => [...prev, { id: tempId, mine: true, body: text, time: now() }]);
    setInput("");
    setError(null);

    start(async () => {
      const res: SendResult = await sendMessage(text, audience);
      if (res.error) {
        setMessages((prev) => prev.filter((m) => m.id !== tempId));
        setError(res.error);
      } else if (res.threadId && !threadId) {
        setThreadId(res.threadId); // active l'abonnement Realtime
      }
    });
  };

  return (
    <>
      {/* thread */}
      <div ref={scrollRef} className="noscroll" style={{ position: "absolute", top: 130, left: 0, right: 0, bottom: 88, overflowY: "auto", padding: "18px 20px 0" }}>
        <div style={{ textAlign: "center", marginBottom: 18 }}>
          <span style={{ font: "500 11px var(--font)", color: colors.inkMute, background: "#EAE7E4", padding: "5px 12px", borderRadius: 12 }}>
            Aujourd&apos;hui
          </span>
        </div>

        {messages.length === 0 && (
          <div style={{ textAlign: "center", marginTop: 40, font: "400 13px var(--font)", color: colors.inkMute }}>
            Écrivez à votre serveur — une question, une demande…
          </div>
        )}

        {messages.map((m) => (
          <div key={m.id} style={{ display: "flex", justifyContent: m.mine ? "flex-end" : "flex-start", marginBottom: 12 }}>
            <div
              style={{
                maxWidth: "76%",
                background: m.mine ? colors.brand : "#fff",
                color: m.mine ? "#fff" : "#333",
                borderRadius: m.mine ? "18px 18px 5px 18px" : "18px 18px 18px 5px",
                padding: "11px 14px",
                font: "400 13px/1.45 var(--font)",
                boxShadow: m.mine ? "0 5px 14px rgba(23,19,28,.12)" : "0 3px 10px rgba(0,0,0,.05)",
              }}
            >
              {m.body}
              <div style={{ font: "400 10px var(--font)", color: m.mine ? "rgba(255,255,255,.7)" : "#b5b5b5", marginTop: 5, textAlign: m.mine ? "right" : "left" }}>
                {m.time}
              </div>
            </div>
          </div>
        ))}

        {error && (
          <div style={{ textAlign: "center", marginTop: 8, font: "500 12px var(--font)", color: colors.danger }}>{error}</div>
        )}
      </div>

      {/* input bar */}
      <form onSubmit={submit} style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "12px 18px 26px", background: "#F6F5F4", display: "flex", alignItems: "center", gap: 10 }}>
        <div style={{ flex: 1, height: 46, background: "#fff", borderRadius: 23, display: "flex", alignItems: "center", padding: "0 18px", boxShadow: "0 4px 12px rgba(0,0,0,.05)" }}>
          <input
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder="Écrivez un message..."
            style={{ flex: 1, border: "none", outline: "none", background: "transparent", font: "400 13px var(--font)", color: "#333" }}
          />
        </div>
        <button
          type="submit"
          disabled={pending || !input.trim()}
          aria-label="Envoyer"
          style={{ width: 46, height: 46, borderRadius: "50%", border: "none", background: colors.brand, display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 8px 18px rgba(23,19,28,.12)", flex: "none", opacity: pending || !input.trim() ? 0.6 : 1 }}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
            <path d="M22 2L11 13" />
            <path d="M22 2l-7 20-4-9-9-4 20-7z" />
          </svg>
        </button>
      </form>
    </>
  );
}
