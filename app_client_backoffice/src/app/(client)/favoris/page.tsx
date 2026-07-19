import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import FavoriteCard from "@/components/menu/FavoriteCard";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";
import { getFavorites } from "@/data/favorites";

export default async function FavoritesPage() {
  const [restaurant, currentUser, favorites] = await Promise.all([
    getRestaurant(),
    getCurrentUser(),
    getFavorites(),
  ]);

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)" }}>
      <StatusBar />

      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <Link href="/menu" aria-label="Menu" style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.logo} alt={restaurant.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </Link>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Favoris</span>
        <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={currentUser.avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
      </div>

      <div className="noscroll" style={{ position: "absolute", top: 96, left: 0, right: 0, bottom: 0, overflowY: "auto", padding: "20px 24px 96px" }}>
        {favorites.length > 0 ? (
          favorites.map((p) => <FavoriteCard key={p.slug} product={p} kitchen={restaurant.name} />)
        ) : (
          <div style={{ textAlign: "center", padding: "60px 20px" }}>
            <div
              style={{
                width: 88,
                height: 88,
                borderRadius: "50%",
                background: "#fff",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                margin: "0 auto 20px",
                boxShadow: "0 8px 22px rgba(0,0,0,.08)",
              }}
            >
              <Icon name="heartOutline" size={38} color={colors.brand} />
            </div>
            <div style={{ font: "700 18px var(--font)", color: colors.ink, marginBottom: 8 }}>
              Aucun favori pour l&apos;instant
            </div>
            <div style={{ font: "400 14px var(--font)", color: colors.inkMute, marginBottom: 24, lineHeight: 1.5 }}>
              Appuyez sur le cœur d&apos;un plat pour le retrouver ici.
            </div>
            <Link
              href="/menu"
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: 8,
                height: 50,
                padding: "0 26px",
                borderRadius: 25,
                background: colors.brand,
                color: "#fff",
                font: "600 15px var(--font)",
                boxShadow: "0 10px 24px rgba(244,104,46,.32)",
              }}
            >
              <Icon name="cart" size={18} color="#fff" strokeWidth={1.8} />
              Découvrir le menu
            </Link>
          </div>
        )}
      </div>

      <BottomNav />
    </div>
  );
}
