import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import FavoriteCard from "@/components/menu/FavoriteCard";
import { colors } from "@/lib/theme";
import { restaurant, currentUser } from "@/data/restaurant";
import { popularProducts } from "@/data/products";

const KITCHENS: Record<string, string> = {
  "hyderabadi-biryani": "Nair Nosh",
  "veg-biryani": "Eat Well",
  "shrimp-noodles": "Sea Spice",
  "choco-lava-cake": "Sweet Tooth",
};

export default function FavoritesPage() {
  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)" }}>
      <StatusBar />

      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <div style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.logo} alt="Canari" style={{ width: 30, height: "auto" }} />
        </div>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Favorites</span>
        <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={currentUser.avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
      </div>

      <div className="noscroll" style={{ position: "absolute", top: 96, left: 0, right: 0, bottom: 0, overflowY: "auto", padding: "20px 24px 96px" }}>
        {popularProducts.map((p) => (
          <FavoriteCard key={p.slug} product={p} kitchen={KITCHENS[p.slug] ?? "Le Canari"} />
        ))}
      </div>

      <BottomNav />
    </div>
  );
}
