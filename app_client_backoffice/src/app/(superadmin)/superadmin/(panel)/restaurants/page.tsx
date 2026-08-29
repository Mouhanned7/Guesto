import { getAllRestaurants, isBackofficeSchemaReady } from "@/data/superadmin";
import { toggleRestaurantActive } from "@/lib/superadmin-actions";
import { price } from "@/lib/format";
import { colors } from "@/lib/theme";
import CreateRestaurantAccount from "@/components/superadmin/CreateRestaurantAccount";
import AccountCredentials from "@/components/superadmin/AccountCredentials";
import RestaurantIdentity from "@/components/superadmin/RestaurantIdentity";
import RestaurantMode from "@/components/superadmin/RestaurantMode";
import RestaurantLog from "@/components/superadmin/RestaurantLog";
import RestaurantPurge from "@/components/superadmin/RestaurantPurge";
import SubmitButton from "@/components/ui/SubmitButton";

const ACCENT = "#8A4FBE";
const COLS = "1.6fr 1.3fr 0.7fr 0.8fr 0.9fr 0.9fr 0.9fr 1fr";

const PLAN_FR: Record<string, string> = { starter: "Starter", pro: "Pro", premium: "Premium" };

/** Tendance vs les 30 jours précédents : ↑ vert / ↓ rouge / — stable. */
function Trend({ cur, prev }: { cur: number; prev: number }) {
  if (prev === 0 && cur === 0) return null;
  if (prev === 0)
    return <span style={{ font: "700 10.5px var(--font)", color: colors.success }}>↑ nouveau</span>;
  const pct = Math.round(((cur - prev) / prev) * 100);
  if (pct === 0) return <span style={{ font: "600 10.5px var(--font)", color: "#9A9299" }}>— stable</span>;
  const up = pct > 0;
  return (
    <span style={{ font: "700 10.5px var(--font)", color: up ? colors.success : colors.danger }}>
      {up ? "↑" : "↓"} {Math.abs(pct)}%
    </span>
  );
}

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
        <span>RESTAURANT</span><span>PROPRIÉTAIRE</span><span>TABLES</span><span>PLAN</span><span>CMD (30 J)</span><span>CLIENTS (30 J)</span><span>CA (30 J)</span><span>STATUT</span>
      </div>

      <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
        {restaurants.map((r) => (
          <div key={r.id} style={{ padding: "16px 20px", borderRadius: 15, background: "#fff", boxShadow: "0 6px 16px rgba(23,19,28,.04)", opacity: r.isActive ? 1 : 0.65 }}>
            <div className="super-resto-row" style={{ display: "grid", gridTemplateColumns: COLS, gap: 12, alignItems: "center" }}>
              <div>
                <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{r.name}</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>{r.city} · inscrit le {r.createdAt}</div>
              </div>
              <div>
                <div style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.ownerName}</div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299" }}>{r.ownerEmail}</div>
              </div>
              {/* Sur mobile (≤640px), la rangée d'en-tête est masquée : chaque
                  valeur récupère son libellé via .super-lbl (invisible sur
                  grand écran, où l'en-tête aligné joue déjà ce rôle). */}
              <span className="super-cell" style={{ display: "flex", flexDirection: "column", gap: 2 }}>
                <span className="super-lbl">TABLES</span>
                <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.tableCount}</span>
              </span>
              <span className="super-cell" style={{ display: "flex", flexDirection: "column", alignItems: "start", gap: 2, justifySelf: "start" }}>
                <span className="super-lbl">PLAN</span>
                <span style={{ padding: "5px 12px", borderRadius: 11, background: r.plan ? "#F5EEF9" : "#F5F3F1", color: r.plan ? ACCENT : "#9A9299", font: "600 12px var(--font)" }}>
                  {r.plan ? PLAN_FR[r.plan] ?? r.plan : "Aucun"}
                </span>
              </span>
              <span className="super-cell" style={{ display: "flex", flexDirection: "column", gap: 2 }}>
                <span className="super-lbl">CMD (30 J)</span>
                <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.orders30}</span>
                <Trend cur={r.orders30} prev={r.ordersPrev30} />
              </span>
              <span className="super-cell" style={{ display: "flex", flexDirection: "column", gap: 2 }}>
                <span className="super-lbl">CLIENTS (30 J)</span>
                <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>{r.clients30}</span>
                <Trend cur={r.clients30} prev={r.clientsPrev30} />
              </span>
              <span className="super-cell" style={{ display: "flex", flexDirection: "column", gap: 2 }}>
                <span className="super-lbl">CA (30 J)</span>
                <span style={{ font: "700 13px var(--font)", color: "#1A1520" }}>{price(r.revenue30)}</span>
              </span>
              <form action={toggleRestaurantActive} style={{ justifySelf: "start" }}>
                <input type="hidden" name="id" value={r.id} />
                <input type="hidden" name="active" value={r.isActive ? "false" : "true"} />
                <SubmitButton
                  title={r.isActive ? "Suspendre ce restaurant" : "Réactiver ce restaurant"}
                  danger={r.isActive}
                  confirmLabel={r.isActive ? "Suspendre" : "Réactiver"}
                  confirmTitle={r.isActive ? `Suspendre « ${r.name} » ?` : `Réactiver « ${r.name} » ?`}
                  confirm={
                    r.isActive
                      ? "Les QR codes cesseront de fonctionner et les clients ne pourront plus commander. Le compte et les données sont conservés — vous pourrez réactiver à tout moment."
                      : "Les QR codes et les commandes redeviennent opérationnels immédiatement."
                  }
                  style={{ padding: "6px 13px", borderRadius: 11, border: "none", background: r.isActive ? "#E7F6EC" : "#FDECEC", color: r.isActive ? colors.success : colors.danger, font: "600 12px var(--font)" }}
                >
                  {r.isActive ? "● Actif — suspendre" : "● Suspendu — réactiver"}
                </SubmitButton>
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

            {/* Type d'établissement (commande à table / carte seule) et QR
                « En ligne » — le couple qui fait vivre un fast-food. */}
            <RestaurantMode
              id={r.id}
              name={r.name}
              menuOnly={r.menuOnly}
              remoteToken={r.remoteToken}
              logoUrl={r.logoUrl}
              color={r.primary}
            />

            {/* Journal d'activité : commandes, paiements et avis récents. */}
            <RestaurantLog id={r.id} />

            {/* Remise à zéro du journal — sous le journal, jamais avant : on ne
                propose pas d'effacer ce qu'on n'a pas encore regardé. */}
            <RestaurantPurge id={r.id} name={r.name} />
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
