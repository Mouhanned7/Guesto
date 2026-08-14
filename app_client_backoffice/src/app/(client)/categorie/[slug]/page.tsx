import { notFound } from "next/navigation";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import CategoryDishes from "@/components/menu/CategoryDishes";
import { getCategory } from "@/data/categories";
import { getProductsByCategory } from "@/data/products";
import { getFavoriteIds } from "@/data/favorites";

export default async function CategoryPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;

  // Les trois lectures partent ENSEMBLE : enchaînées, elles ajoutaient deux
  // allers-retours Supabase (250-400 ms chacun) à l'ouverture d'une catégorie
  // — le geste le plus fréquent de toute l'app client.
  //
  // `dishes` : UNIQUEMENT les plats de cette catégorie. Auparavant, une
  // catégorie de moins de 4 plats était « complétée » avec des produits pris
  // ailleurs : les mêmes plats apparaissaient dans TOUTES les catégories, et
  // le client pouvait commander une boisson depuis « Desserts ». Une
  // catégorie peu fournie doit rester peu fournie.
  const [category, dishes, favoriteIds] = await Promise.all([
    getCategory(slug),
    getProductsByCategory(slug),
    getFavoriteIds(),
  ]);
  if (!category) notFound();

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
