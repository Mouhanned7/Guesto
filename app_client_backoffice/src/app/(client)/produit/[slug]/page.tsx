import { notFound } from "next/navigation";
import ProductDetails from "@/components/menu/ProductDetails";
import { getProduct, getProductsByCategory } from "@/data/products";
import { getDishReviews } from "@/data/reviews";
import { getRestaurant } from "@/data/restaurant";
import { isFavorite } from "@/data/favorites";

export default async function ProductPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const [product, restaurant] = await Promise.all([
    getProduct(slug),
    getRestaurant(),
  ]);
  if (!product) notFound();

  const [reviews, sameCategory, favorite] = await Promise.all([
    getDishReviews(product.id),
    getProductsByCategory(product.categorySlug),
    isFavorite(product.id),
  ]);

  const similar = sameCategory
    .filter((p) => p.id !== product.id)
    .slice(0, 3)
    .map((p) => ({ id: p.id, slug: p.slug, name: p.name, kitchen: restaurant.name, price: p.price, image: p.image }));

  return (
    <ProductDetails
      product={product}
      reviews={reviews}
      similar={similar}
      initialFavorite={favorite}
    />
  );
}
