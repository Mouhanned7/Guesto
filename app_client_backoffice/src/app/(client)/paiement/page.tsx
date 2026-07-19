import PaymentView from "@/components/cart/PaymentView";
import { getCart } from "@/data/cart";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";

/** Écran de paiement : total réel de la commande en cours de la table. */
export default async function PaymentPage() {
  const [cart, restaurant, currentUser] = await Promise.all([
    getCart(),
    getRestaurant(),
    getCurrentUser(),
  ]);
  const total = (cart?.lines ?? []).reduce((s, l) => s + l.price * l.qty, 0);
  const itemCount = (cart?.lines ?? []).reduce((s, l) => s + l.qty, 0);
  // Plats notables dans le pop-up d'avis (ceux liés à un produit du menu).
  const lines = (cart?.lines ?? [])
    .filter((l) => l.slug)
    .map((l) => ({ slug: l.slug as string, name: l.name, image: l.image }));

  return (
    <PaymentView
      total={total}
      itemCount={itemCount}
      table={restaurant.table}
      points={currentUser.points}
      isGuest={currentUser.isGuest}
      orderId={cart?.orderId ?? null}
      lines={lines}
    />
  );
}
