import RatingView from "@/components/cart/RatingView";
import { getPopularProducts } from "@/data/products";

export default async function RatingPage() {
  const products = await getPopularProducts();
  const dishes = products.slice(0, 2).map((p) => ({ name: p.name, image: p.image }));
  return <RatingView dishes={dishes} />;
}
