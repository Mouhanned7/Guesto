import { getAllRestaurants, isBackofficeSchemaReady } from "@/data/superadmin";
import { toggleRestaurantActive } from "@/lib/superadmin-actions";
import { price } from "@/lib/format";
import { colors } from "@/lib/theme";
import CreateRestaurantAccount from "@/components/superadmin/CreateRestaurantAccount";
import AccountCredentials from "@/components/superadmin/AccountCredentials";
import RestaurantIdentity from "@/components/superadmin/RestaurantIdentity";

const ACCENT = "#8A4FBE";
const COLS = "1.6fr 1.3fr 0.7fr 0.8fr 0.9fr 0.9fr 1fr";

const PLAN_FR: Record<string, string> = { starter: "Starter", pro: "Pro", premium: "Premium" };

export default async function SuperRestaurantsPage() {
  // Patch SQL absent : le layout affiche l'écran d'installation.
  if (!(await isBackofficeSchemaReady())) return null;

  const restaurants = await getAllRestaurants();
  const active = restaurants.filter((r) => r.isActive).length;

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Restaurants partenaires</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        {restaurants.length} inscrit{restaurants.length > 1 ? "s" : ""} · {active} actif{active > 1 ? "s" : ""}
      </div>

      <CreateRestaurantAccount />

      {/* header */}
      <div className="admin-table-head" style={{ display: "grid", gridTemplateColumns: COLS, gap: 12, padding: "22px 20px 10px", font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".04em" }}>
        <span>RESTAURANT</span><span>PROPRIÉTAIRE</span><span>TABLES</span><span>PLAN</span><span>CMD (30 J)</span><span>CA (30 J)</span><span>STATUT</span>
      </div>

      <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
        {restaurants.map((r) => (
          <div key={r.id} style={{ padding: "16px 20px", borderRadius: 15, background: "#fff", boxShadow: "0 6px 16px rgba(23,19,28,.04)", opacity: r.isActive ? 1 : 0.65 }}>
            <div style={{ display: "grid", gridTemplateColumns: COLS, gap: 12, alignItems: "center" }}>
              <div>
                <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{r.name}</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>{r.city} · inscrit le {r.createdAt}</div>
              </div>
              <div>
                <div style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.ownerName}</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{r.ownerEmail}</div>
              </div>
              <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.tableCount}</span>
              <span style={{ justifySelf: "start", padding: "5px 12px", borderRadius: 11, background: r.plan ? "#F5EEF9" : "#F5F3F1", color: r.plan ? ACCENT : "#9A9299", font: "600 12px var(--font)" }}>
                {r.plan ? PLAN_FR[r.plan] ?? r.plan : "Aucun"}
              </span>
              <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.orders30}</span>
              <span style={{ font: "700 13px var(--font)", color: "#1A1520" }}>{price(r.revenue30)}</span>
              <form action={toggleRestaurantActive} style={{ justifySelf: "start" }}>
                <input type="hidden" name="id" value={r.id} />
                <input type="hidden" name="active" value={r.isActive ? "false" : "true"} />
                <button
                  type="submit"
                  title={r.isActive ? "Suspendre ce restaurant" : "Réactiver ce restaurant"}
                  style={{ padding: "6px 13px", borderRadius: 11, border: "none", cursor: "pointer", background: r.isActive ? "#E7F6EC" : "#FDECEC", color: r.isActive ? colors.success : colors.danger, font: "600 12px var(--font)" }}
                >
                  {r.isActive ? "● Actif — suspendre" : "● Suspendu — réactiver"}
                </button>
              </form>
            </div>
            {/* Identité (nom / logo / thème) : l'owner la publie UNE fois, puis
                elle se verrouille. Les demandes de changement remontent à
                l'équipe Guesto, qui les applique ICI — sans jamais rendre la
                main à l'owner. */}
            <RestaurantIdentity
              id={r.id}
              name={r.name}
              primary={r.primary}
              secondary={r.secondary}
              font={r.font}
              logoUrl={r.logoUrl}
              googleMapsUrl={r.googleMapsUrl}
              coverUrl={r.coverUrl}
              instagramUrl={r.instagramUrl}
              facebookUrl={r.facebookUrl}
            />

            <AccountCredentials userId={r.ownerId} email={r.ownerEmail} kind="restaurant" label={r.name} />
          </div>
        ))}
        {restaurants.length === 0 && (
          <div style={{ padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucun restaurant inscrit pour le moment.
          </div>
        )}
      </div>
    </div>
  );
}
