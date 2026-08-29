import { redirect } from "next/navigation";
import PaymentView from "@/components/cart/PaymentView";
import { getCart } from "@/data/cart";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";
import { requireOrdering } from "@/lib/features";

/** Écran de paiement : total réel de la commande en cours de la table. */
export default async function PaymentPage() {
  // Carte seule (fast-food) : cet écran n'a pas de sens sans commande.
  await requireOrdering();

  const [cart, restaurant, currentUser] = await Promise.all([
    getCart(),
    getRestaurant(),
    getCurrentUser(),
  ]);

  // ORDRE DES ÉTAPES : le paiement ne s'ouvre qu'une fois la commande SERVIE
  // — même en tapant l'URL directement. Avant : retour au panier, qui affiche
  // l'étape en cours. Une demande d'encaissement déjà déposée renvoie aussi
  // au panier (« le serveur arrive »).
  if (!cart || cart.status !== "served" || cart.paymentStatus === "paid" || cart.hasPendingPayment) {
    redirect("/panier");
  }
  const total = (cart?.lines ?? []).reduce((s, l) => s + l.price * l.qty, 0);
  const itemCount = (cart?.lines ?? []).reduce((s, l) => s + l.qty, 0);

  // L'avis n'est plus demandé ici : il est proposé depuis le panier une fois
  // que le SERVEUR a confirmé l'encaissement (cf. CartView).
  return (
    <PaymentView
      total={total}
      itemCount={itemCount}
      table={restaurant.table}
      points={currentUser.points}
      isGuest={currentUser.isGuest}
      orderId={cart?.orderId ?? null}
    />
  );
}
