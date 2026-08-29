import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import DishCard from "@/components/menu/DishCard";
import { colors } from "@/lib/theme";
import { getPopularProducts } from "@/data/products";
import { getFavoriteIds } from "@/data/favorites";

/**
 * « Les plus populaires » en entier.
 *
 * Le « Voir tout » de l'accueil ouvrait la PREMIÈRE CATÉGORIE du menu — celle
 * qui se trouvait en tête, sans aucun rapport avec ce que les convives
 * commandent le plus. Le classement est le même que celui de l'accueil
 * (`getPopularProducts`) : nombre de commandes d'abord, plats marqués
 * « populaires » ensuite, carte telle quelle en dernier recours — mais sans
 * la coupe à huit.
 */
export default async function PopularPage() {
  const [popular, favoriteIds] = await Promise.all([
    getPopularProducts(200),
    getFavoriteIds(),
  ]);

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "transparent",
        display: "flex",
        flexDirection: "column",
      }}
    >
      <StatusBar />

      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Les plus populaires</span>
        <div style={{ width: 44 }} />
      </div>

      <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "18px 24px 100px" }}>
        {popular.length === 0 ? (
          <div style={{ textAlign: "center", padding: "48px 20px", font: "500 14px var(--font)", color: colors.inkMute }}>
            La carte est encore vide — revenez dans un moment&nbsp;!
          </div>
        ) : (
          <>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginBottom: 16 }}>
              {popular.length} plat{popular.length > 1 ? "s" : ""}, les plus commandés en premier
            </div>
            <div className="dish-grid">
              {popular.map((p) => (
                <DishCard
                  key={p.slug}
                  product={p}
                  height="var(--dish-h, 158px)"
                  radius={20}
                  favorite={favoriteIds.has(p.id)}
                />
              ))}
            </div>
          </>
        )}
      </div>
    </div>
  );
}
