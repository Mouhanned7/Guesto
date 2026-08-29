import Link from "next/link";
import { getAllRestaurants, getAllServers, isBackofficeSchemaReady } from "@/data/superadmin";
import SupportChat from "@/components/support/SupportChat";

const ACCENT = "#8A4FBE";

/**
 * Messagerie interne de l'équipe Guesto : un fil par restaurant partenaire,
 * et un fil par serveur (patch support-chat-server.sql). L'interlocuteur
 * sélectionné passe par l'URL (?resto= ou ?serveur=) — un lien partageable
 * entre membres de l'équipe, et pas d'état perdu au rechargement.
 */
export default async function SuperMessagesPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  if (!(await isBackofficeSchemaReady())) return null;

  const [params, restaurants, servers] = await Promise.all([
    searchParams,
    getAllRestaurants(),
    getAllServers(),
  ]);
  const wantedResto = typeof params.resto === "string" ? params.resto : "";
  const wantedServer = typeof params.serveur === "string" ? params.serveur : "";

  const selectedServer = wantedServer
    ? servers.find((s) => s.id === wantedServer) ?? null
    : null;
  const selectedResto = selectedServer
    ? null
    : restaurants.find((r) => r.id === wantedResto) ?? restaurants[0] ?? null;

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Messages</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Discussion directe avec chaque restaurant partenaire et chaque serveur —
        l&apos;autre partie reçoit une notification et répond depuis son application.
      </div>

      {restaurants.length === 0 && servers.length === 0 ? (
        <div style={{ marginTop: 22, padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
          Aucun restaurant ni serveur inscrit pour le moment.
        </div>
      ) : (
        <div className="admin-stack-sm" style={{ display: "grid", gridTemplateColumns: "260px 1fr", gap: 18, marginTop: 22, alignItems: "start" }}>
          {/* Colonne : restaurants puis serveurs */}
          <div style={{ background: "#fff", borderRadius: 15, padding: 10, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
            <div style={{ font: "600 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", padding: "6px 8px 8px" }}>
              RESTAURANTS ({restaurants.length})
            </div>
            <div style={{ display: "flex", flexDirection: "column", gap: 4, maxHeight: 300, overflowY: "auto" }} className="noscroll">
              {restaurants.map((r) => {
                const active = selectedResto?.id === r.id;
                return (
                  <Link
                    key={r.id}
                    href={`/superadmin/messages?resto=${r.id}`}
                    style={{ display: "block", padding: "10px 11px", borderRadius: 11, background: active ? "#F5EEF9" : "transparent", textDecoration: "none" }}
                  >
                    <div style={{ font: "700 13px var(--font)", color: active ? ACCENT : "#1A1520" }}>{r.name}</div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 1 }}>
                      {r.city} · {r.ownerName}
                    </div>
                  </Link>
                );
              })}
            </div>

            <div style={{ font: "600 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", padding: "12px 8px 8px", borderTop: "1px solid #F0EDEA", marginTop: 8 }}>
              SERVEURS ({servers.length})
            </div>
            <div style={{ display: "flex", flexDirection: "column", gap: 4, maxHeight: 300, overflowY: "auto" }} className="noscroll">
              {servers.map((s) => {
                const active = selectedServer?.id === s.id;
                return (
                  <Link
                    key={s.id}
                    href={`/superadmin/messages?serveur=${s.id}`}
                    style={{ display: "block", padding: "10px 11px", borderRadius: 11, background: active ? "#F5EEF9" : "transparent", textDecoration: "none" }}
                  >
                    <div style={{ font: "700 13px var(--font)", color: active ? ACCENT : "#1A1520" }}>{s.name}</div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 1 }}>
                      {s.code || "—"}
                      {s.activeTeams.length > 0 ? ` · ${s.activeTeams.join(", ")}` : " · sans équipe"}
                    </div>
                  </Link>
                );
              })}
            </div>
          </div>

          {/* Colonne : fil de l'interlocuteur sélectionné */}
          {selectedServer ? (
            <div style={{ background: "#fff", borderRadius: 15, padding: 20, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
              <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap", marginBottom: 14 }}>
                <div>
                  <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{selectedServer.name}</div>
                  <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
                    Serveur · {selectedServer.email}
                  </div>
                </div>
                <Link
                  href={`/superadmin/serveurs`}
                  style={{ padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", color: "#5C5560", font: "600 11.5px var(--font)", textDecoration: "none" }}
                >
                  Voir la fiche
                </Link>
              </div>
              <SupportChat serverId={selectedServer.id} side="admin" height={420} />
            </div>
          ) : selectedResto ? (
            <div style={{ background: "#fff", borderRadius: 15, padding: 20, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
              <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap", marginBottom: 14 }}>
                <div>
                  <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{selectedResto.name}</div>
                  <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
                    {selectedResto.ownerName} · {selectedResto.ownerEmail}
                  </div>
                </div>
                <Link
                  href={`/superadmin/restaurants`}
                  style={{ padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", color: "#5C5560", font: "600 11.5px var(--font)", textDecoration: "none" }}
                >
                  Voir la fiche
                </Link>
              </div>
              <SupportChat restaurantId={selectedResto.id} side="admin" height={420} />
            </div>
          ) : null}
        </div>
      )}
    </div>
  );
}
