import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import MessagingFab from "@/components/navigation/MessagingFab";
import SectionHeader from "@/components/ui/SectionHeader";
import Icon from "@/components/ui/Icon";
import DishCard from "@/components/menu/DishCard";
import CategoryTile from "@/components/menu/CategoryTile";
import OfferBanner from "@/components/menu/OfferBanner";
import { gradients, colors } from "@/lib/theme";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";
import { getCategories } from "@/data/categories";
import { getPopularProducts } from "@/data/products";
import { getFavoriteIds } from "@/data/favorites";
import { getUnreadMessageCount } from "@/data/messages";

export default async function MenuHomePage() {
  const [restaurant, currentUser, categories, popularProducts, favoriteIds, unread] = await Promise.all([
    getRestaurant(),
    getCurrentUser(),
    getCategories(),
    getPopularProducts(),
    getFavoriteIds(),
    getUnreadMessageCount(),
  ]);
  // Bannière d'offre : premier plat portant un badge réel (sinon rien d'inventé).
  const offer = popularProducts.find((p) => p.badge) ?? null;

  return (
    <div style={{ position: "absolute", inset: 0, background: "#fff", display: "flex", flexDirection: "column" }}>
      <div className="noscroll" style={{ flex: 1, overflowY: "auto", position: "relative" }}>
        <div
          style={{
            position: "absolute",
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            background: gradients.peach,
          }}
        />

        <div style={{ position: "relative" }}>
          <StatusBar time="10:40" />

          {/* brand row */}
          <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 24px 0" }}>
            <div
              style={{
                width: 44,
                height: 44,
                borderRadius: 13,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                flex: "none",
                background: "#fff",
                boxShadow: "0 4px 12px rgba(0,0,0,.08)",
              }}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={restaurant.logo} alt={restaurant.name} style={{ width: 30, height: "auto" }} />
            </div>
            <div style={{ flex: 1, textAlign: "center", lineHeight: 1.3 }}>
              <div style={{ font: "600 20px var(--font)", color: "#222" }}>{restaurant.name}</div>
              <div
                style={{
                  display: "inline-flex",
                  alignItems: "center",
                  gap: 5,
                  marginTop: 5,
                  padding: "3px 11px",
                  borderRadius: 13,
                  background: "#FAD9CC",
                }}
              >
                <Icon name="utensils" size={13} color={colors.brand} strokeWidth={2} />
                <span style={{ font: "600 12px var(--font)", color: colors.brand }}>
                  {restaurant.mode} · Table {restaurant.table}
                </span>
              </div>
            </div>
            <Link
              href="/profil"
              style={{
                width: 44,
                height: 44,
                borderRadius: "50%",
                overflow: "hidden",
                flex: "none",
                boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)",
              }}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={currentUser.avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
            </Link>
          </div>

          {/* special offers — affichées seulement si un plat porte un badge réel */}
          {offer && (
            <>
              <SectionHeader title="À la une" />
              <OfferBanner
                percent={offer.badge ?? ""}
                title={<>{offer.name}</>}
                image={offer.image}
              />
            </>
          )}

          {/* popular food */}
          <SectionHeader
            title="Les plus populaires"
            action="Voir tout ›"
            href={`/categorie/${categories[0]?.slug ?? ""}`}
          />
          <div style={{ display: "flex", gap: 16, padding: "16px 24px 4px", overflowX: "auto" }} className="noscroll">
            {popularProducts.map((p) => (
              <DishCard key={p.slug} product={p} width={168} height={210} fixed favorite={favoriteIds.has(p.id)} />
            ))}
          </div>

          {/* categories */}
          <SectionHeader title="Mes catégories" action={`${categories.length} catégories`} muted />
          <div
            style={{
              display: "grid",
              gridTemplateColumns: "1fr 1fr 1fr",
              gap: 14,
              padding: "16px 24px 0",
            }}
          >
            {categories.map((c) => (
              <CategoryTile
                key={c.slug}
                name={c.name}
                image={c.image}
                href={`/categorie/${c.slug}`}
              />
            ))}
          </div>

          <div style={{ height: 116 }} />
        </div>
      </div>

      <MessagingFab count={unread} bottom={100} />
      <BottomNav />
    </div>
  );
}
