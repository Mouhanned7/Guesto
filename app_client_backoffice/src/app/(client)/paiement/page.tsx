import PaymentView from "@/components/cart/PaymentView";
import { getCart } from "@/data/cart";
import { getRestaurant } from "@/data/restaurant";

/** Écran de paiement : total réel de la commande en cours de la table. */
export default async function PaymentPage() {
  const [cart, restaurant] = await Promise.all([getCart(), getRestaurant()]);
  const total = (cart?.lines ?? []).reduce((s, l) => s + l.price * l.qty, 0);
  const itemCount = (cart?.lines ?? []).reduce((s, l) => s + l.qty, 0);

  return <PaymentView total={total} itemCount={itemCount} table={restaurant.table} />;
}
