import Link from "next/link";
import { getAllRestaurants, isBackofficeSchemaReady } from "@/data/superadmin";
import SupportChat from "@/components/support/SupportChat";

const ACCENT = "#8A4FBE";

/**
 * Messagerie interne de l'équipe Guesto : un fil par restaurant partenaire.
 * Le restaurant sélectionné passe par l'URL (?resto=) — un lien partageable
 * entre membres de l'équipe, et pas d'état perdu au rechargement.
 */
export default async function SuperMessagesPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  if (!(await isBackofficeSchemaReady())) return null;

  const [params, restaurants] = await Promise.all([searchParams, getAllRestaurants()]);
  const wanted = typeof params.resto === "string" ? params.resto : "";
  const selected = restaurants.find((r) => r.id === wanted) ?? restaurants[0] ?? null;

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Messages</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Discussion directe avec chaque restaurant partenaire — le propriétaire reçoit
        une notification et répond depuis son back-office.
      </div>

      {restaurants.length === 0 ? (
        <div style={{ marginTop: 22, padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
          Aucun restaurant inscrit pour le moment.
        </div>
      ) : (
        <div className="admin-stack-sm" style={{ display: "grid", gridTemplateColumns: "260px 1fr", gap: 18, marginTop: 22, alignItems: "start" }}>
          {/* Colonne : restaurants */}
          <div style={{ background: "#fff", borderRadius: 15, padding: 10, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
            <div style={{ font: "600 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", padding: "6px 8px 8px" }}>
              RESTAURANTS ({restaurants.length})
            </div>
            <div style={{ display: "flex", flexDirection: "column", gap: 4, maxHeight: 460, overflowY: "auto" }} className="noscroll">
              {restaurants.map((r) => {
                const active = selected?.id === r.id;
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
          </div>

          {/* Colonne : fil du restaurant sélectionné */}
          {selected && (
            <div style={{ background: "#fff", borderRadius: 15, padding: 20, boxShadow: "0 6px 16px rgba(23,19,28,.04)" }}>
              <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap", marginBottom: 14 }}>
                <div>
                  <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{selected.name}</div>
                  <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
                    {selected.ownerName} · {selected.ownerEmail}
                  </div>
                </div>
                <Link
                  href={`/superadmin/restaurants`}
                  style={{ padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", color: "#5C5560", font: "600 11.5px var(--font)", textDecoration: "none" }}
                >
                  Voir la fiche
                </Link>
              </div>
              <SupportChat restaurantId={selected.id} side="admin" height={420} />
            </div>
          )}
        </div>
      )}
    </div>
  );
}
