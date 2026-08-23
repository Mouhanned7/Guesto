import CartView from "@/components/cart/CartView";
import { getCart } from "@/data/cart";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";

/**
 * Panier réel : commande `selection` de la table (Supabase), éditable jusqu'à
 * l'envoi au serveur (`pending_confirmation`). Vide tant que rien n'est ajouté.
 */
export default async function CartPage() {
  const [cart, restaurant, currentUser] = await Promise.all([
    getCart(),
    getRestaurant(),
    getCurrentUser(),
  ]);

  return (
    <CartView
      orderId={cart?.orderId ?? null}
      status={cart?.status ?? "selection"}
      orderNumber={cart?.orderNumber ?? null}
      paymentStatus={cart?.paymentStatus ?? "unpaid"}
      hasPendingPayment={cart?.hasPendingPayment ?? false}
      items={cart?.lines ?? []}
      tableLabel={cart?.tableLabel ?? ""}
      server={cart?.server ?? null}
      initialNote={cart?.note ?? ""}
      logo={restaurant.logo}
      avatar={currentUser.avatar}
      googleMapsUrl={restaurant.googleMapsUrl}
      instagramUrl={restaurant.instagramUrl}
      facebookUrl={restaurant.facebookUrl}
    />
  );
}
