import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import ClientReply from "@/components/admin/ClientReply";
import { colors } from "@/lib/theme";
import { getClientThreads, getClientThreadMessages } from "@/data/admin";

/**
 * Messagerie CLIENT ↔ DIRECTION.
 *
 * Le convive écrit depuis le profil du restaurant (app client → « Écrire au
 * restaurant »). Ce fil est distinct du chat de salle : une réclamation, une
 * demande de réservation ou un remerciement ne passent pas sous les yeux de
 * l'équipe en service (RLS, supabase/chat-client-owner.sql).
 *
 * Le fil ouvert passe par l'URL (`?fil=`) — la page reste un composant
 * serveur, et le lien se partage entre le comptoir et le bureau.
 */
export default async function AdminMessagesPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const wanted = typeof params.fil === "string" ? params.fil : "";

  const threads = await getClientThreads();
  const selected = threads.find((t) => t.id === wanted) ?? threads[0] ?? null;
  const messages = selected ? await getClientThreadMessages(selected.id) : [];

  const when = (iso: string) =>
    new Date(iso).toLocaleString("fr-FR", {
      day: "2-digit",
      month: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
    });

  return (
    <div>
      {/* Un message arrive pendant qu'on regarde l'écran : il doit apparaître. */}
      <RealtimeRefresher tables={["chat_messages", "chat_threads"]} />

      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Messages clients</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Écrits depuis le profil de votre restaurant. Vos réponses arrivent
        directement sur le téléphone du client — l&apos;équipe de salle ne voit
        pas ces échanges.
      </div>

      {threads.length === 0 ? (
        <div style={{ marginTop: 22, padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px/1.6 var(--font)", color: "#9A9299", textAlign: "center" }}>
          Aucun message pour le moment.
          <br />
          Si vous en attendez, vérifiez que <b>supabase/chat-client-owner.sql</b> a
          bien été exécuté.
        </div>
      ) : (
        <div className="admin-stack-sm" style={{ display: "grid", gridTemplateColumns: "260px 1fr", gap: 18, marginTop: 22, alignItems: "start" }}>
          {/* Colonne : les fils, le plus récent en tête */}
          <div style={{ background: "#fff", borderRadius: 15, padding: 10, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
            <div style={{ font: "600 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", padding: "6px 8px 8px" }}>
              CONVERSATIONS ({threads.length})
            </div>
            <div className="noscroll" style={{ display: "flex", flexDirection: "column", gap: 4, maxHeight: 460, overflowY: "auto" }}>
              {threads.map((t) => {
                const active = selected?.id === t.id;
                return (
                  <Link
                    key={t.id}
                    href={`/admin/messages?fil=${t.id}`}
                    style={{ display: "block", padding: "10px 11px", borderRadius: 11, background: active ? "#FCEAE2" : "transparent", textDecoration: "none" }}
                  >
                    <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                      <span style={{ font: "700 13px var(--font)", color: active ? colors.brand : "#1A1520", flex: 1, minWidth: 0, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                        {t.label}
                      </span>
                      {t.unread > 0 && (
                        <span style={{ flex: "none", minWidth: 18, height: 18, padding: "0 5px", borderRadius: 9, background: colors.brand, color: "#fff", font: "700 10.5px var(--font)", display: "grid", placeItems: "center" }}>
                          {t.unread}
                        </span>
                      )}
                    </div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                      {t.lastMessage || "—"}
                    </div>
                  </Link>
                );
              })}
            </div>
          </div>

          {/* Colonne : le fil sélectionné */}
          {selected && (
            <div style={{ background: "#fff", borderRadius: 15, padding: 20, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
              <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{selected.label}</div>
              <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2, marginBottom: 14 }}>
                Dernier message : {when(selected.lastAt)}
              </div>

              <div className="noscroll" style={{ height: 400, overflowY: "auto", background: "#F9F7F5", borderRadius: 14, padding: 14, display: "flex", flexDirection: "column", gap: 10 }}>
                {messages.length === 0 && (
                  <div style={{ margin: "auto", font: "500 12.5px var(--font)", color: "#9A9299" }}>
                    Aucun message dans ce fil.
                  </div>
                )}
                {messages.map((m) => (
                  <div key={m.id} style={{ display: "flex", justifyContent: m.mine ? "flex-end" : "flex-start" }}>
                    <div style={{ maxWidth: "78%" }}>
                      <div
                        style={{
                          padding: "10px 13px",
                          borderRadius: 14,
                          background: m.mine ? colors.brand : "#fff",
                          color: m.mine ? "#fff" : "#1A1520",
                          font: "500 13px/1.5 var(--font)",
                          boxShadow: m.mine ? "none" : "0 3px 10px rgba(23,19,28,.06)",
                          whiteSpace: "pre-wrap",
                          wordBreak: "break-word",
                        }}
                      >
                        {m.body}
                      </div>
                      <div style={{ font: "500 10.5px var(--font)", color: "#9A9299", marginTop: 3, textAlign: m.mine ? "right" : "left" }}>
                        {m.mine ? "Vous" : "Client"} · {when(m.at)}
                      </div>
                    </div>
                  </div>
                ))}
              </div>

              <ClientReply threadId={selected.id} />
            </div>
          )}
        </div>
      )}
    </div>
  );
}
