import PaymentView from "@/components/cart/PaymentView";
import { getCart } from "@/data/cart";

/** Écran de paiement : total réel de la commande en cours de la table. */
export default async function PaymentPage() {
  const cart = await getCart();
  const total = (cart?.lines ?? []).reduce((s, l) => s + l.price * l.qty, 0);
  const itemCount = (cart?.lines ?? []).reduce((s, l) => s + l.qty, 0);

  return <PaymentView total={total} itemCount={itemCount} />;
}
