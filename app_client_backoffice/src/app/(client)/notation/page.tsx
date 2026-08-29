import RatingView from "@/components/cart/RatingView";
import { getLatestOrder } from "@/data/orders";
import { getPopularProducts } from "@/data/products";
import { getRestaurant } from "@/data/restaurant";
import { requireOrdering } from "@/lib/features";

export default async function RatingPage() {
  // Carte seule (fast-food) : cet écran n'a pas de sens sans commande.
  await requireOrdering();

  const [order, restaurant] = await Promise.all([getLatestOrder(), getRestaurant()]);

  // Plats réellement commandés ; sinon (aucune commande) repli sur le menu.
  // DÉDUPLIQUÉS par nom : un même plat peut occuper plusieurs lignes de la
  // commande (ajout après confirmation) — on ne le fait noter qu'une fois,
  // et des noms dupliqués cassaient les clés React de la liste.
  let dishes = (order?.dishes ?? []).filter(
    (d, i, arr) => arr.findIndex((x) => x.name === d.name) === i,
  );
  if (dishes.length === 0) {
    const products = await getPopularProducts();
    dishes = products.slice(0, 2).map((p) => ({ name: p.name, image: p.image }));
  }

  return (
    <RatingView
      dishes={dishes.slice(0, 4)}
      orderId={order?.orderId ?? null}
      orderNumber={order?.orderNumber ?? null}
      restaurantName={restaurant.name}
      googleMapsUrl={restaurant.googleMapsUrl}
      instagramUrl={restaurant.instagramUrl}
      facebookUrl={restaurant.facebookUrl}
    />
  );
}
