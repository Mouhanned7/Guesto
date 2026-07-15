import { notFound } from "next/navigation";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import BackButton from "@/components/navigation/BackButton";
import CategoryDishes from "@/components/menu/CategoryDishes";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { getCategory } from "@/data/categories";
import { getProducts, getProductsByCategory } from "@/data/products";
import { getFavoriteIds } from "@/data/favorites";

export default async function CategoryPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const category = await getCategory(slug);
  if (!category) notFound();

  let dishes = await getProductsByCategory(slug);
  if (dishes.length < 4) {
    const all = await getProducts();
    const shown = new Set(dishes.map((d) => d.id));
    const extra = all.filter((p) => !shown.has(p.id));
    dishes = [...dishes, ...extra].slice(0, 6);
  }
  const favoriteIds = await getFavoriteIds();

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)",
        display: "flex",
        flexDirection: "column",
      }}
    >
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>{category.name}</span>
        <div style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
          <Icon name="search" size={20} color="#1a1a1a" strokeWidth={1.9} />
        </div>
      </div>

      {/* filtres + tri + grille (interactifs) */}
      <CategoryDishes dishes={dishes} favoriteIds={[...favoriteIds]} />

      <BottomNav />
    </div>
  );
}
