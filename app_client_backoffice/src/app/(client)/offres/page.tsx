import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import BackButton from "@/components/navigation/BackButton";
import DishCard from "@/components/menu/DishCard";
import { colors } from "@/lib/theme";
import { getOfferProducts } from "@/data/products";
import { getFavoriteIds } from "@/data/favorites";

/** Page « Offres du moment » : tous les plats badgés (gérés côté back-office). */
export default async function OffersPage() {
  const [offers, favoriteIds] = await Promise.all([getOfferProducts(), getFavoriteIds()]);

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)",
        display: "flex",
        flexDirection: "column",
      }}
    >
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Offres du moment</span>
        <div style={{ width: 44 }} />
      </div>

      <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "18px 24px 100px" }}>
        {offers.length === 0 ? (
          <div style={{ textAlign: "center", padding: "48px 20px", font: "500 14px var(--font)", color: colors.inkMute }}>
            Aucune offre en cours pour le moment — revenez bientôt !
          </div>
        ) : (
          <>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginBottom: 16 }}>
              {offers.length} plat{offers.length > 1 ? "s" : ""} en promotion
            </div>
            <div className="dish-grid">
              {offers.map((p) => (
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

      <BottomNav />
    </div>
  );
}
