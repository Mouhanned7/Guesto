import RatingView from "@/components/cart/RatingView";
import { getLatestOrder } from "@/data/orders";
import { getPopularProducts } from "@/data/products";

export default async function RatingPage() {
  const order = await getLatestOrder();

  // Plats réellement commandés ; sinon (aucune commande) repli sur le menu.
  let dishes = order?.dishes ?? [];
  if (dishes.length === 0) {
    const products = await getPopularProducts();
    dishes = products.slice(0, 2).map((p) => ({ name: p.name, image: p.image }));
  }

  return (
    <RatingView
      dishes={dishes.slice(0, 4)}
      orderId={order?.orderId ?? null}
      orderNumber={order?.orderNumber ?? null}
    />
  );
}
