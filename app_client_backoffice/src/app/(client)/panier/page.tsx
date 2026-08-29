import CartView from "@/components/cart/CartView";
import { getCart } from "@/data/cart";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";
import { requireOrdering } from "@/lib/features";
import { REMOTE_TABLE_LABEL } from "@/lib/qr-config";

/**
 * Panier réel : commande `selection` de la table (Supabase), éditable jusqu'à
 * l'envoi au serveur (`pending_confirmation`). Vide tant que rien n'est ajouté.
 */
export default async function CartPage() {
  // Carte seule (fast-food) : cet écran n'a pas de sens sans commande.
  await requireOrdering();

  const [cart, restaurant, currentUser] = await Promise.all([
    getCart(),
    getRestaurant(),
    getCurrentUser(),
  ]);

  // Table « En ligne » : la table VIRTUELLE des liens partagés. Le convive
  // n'est pas forcément dans la salle — on lui proposera de laisser un numéro
  // de rappel avant l'envoi.
  const enLigne =
    (cart?.tableLabel ?? "").trim().toLowerCase() === REMOTE_TABLE_LABEL.toLowerCase();

  return (
    <CartView
      orderId={cart?.orderId ?? null}
      status={cart?.status ?? "selection"}
      orderNumber={cart?.orderNumber ?? null}
      paymentStatus={cart?.paymentStatus ?? "unpaid"}
      hasPendingPayment={cart?.hasPendingPayment ?? false}
      items={cart?.lines ?? []}
      tableLabel={cart?.tableLabel ?? ""}
      remoteTable={enLigne}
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
