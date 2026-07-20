import { notFound } from "next/navigation";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import CategoryDishes from "@/components/menu/CategoryDishes";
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
        background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)",
        display: "flex",
        flexDirection: "column",
      }}
    >
      <StatusBar time="10:40" />

      {/* recherche pleine largeur + tri + grille (interactifs) */}
      <CategoryDishes dishes={dishes} favoriteIds={[...favoriteIds]} categoryName={category.name} />

      <BottomNav />
    </div>
  );
}
