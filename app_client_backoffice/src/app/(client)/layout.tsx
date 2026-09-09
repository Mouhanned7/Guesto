import PhoneFrame from "@/components/device/PhoneFrame";
import AppBackdrop from "@/components/device/AppBackdrop";
import ServiceWorker from "@/components/device/ServiceWorker";
import CartFab from "@/components/navigation/CartFab";
import PullToRefresh from "@/components/device/PullToRefresh";
import RestaurantPicker from "@/components/device/RestaurantPicker";
import { MenuOnlyProvider } from "@/lib/menu-only";
import OneSignalProvider from "@/components/push/OneSignalProvider";
import { ToastProvider } from "@/components/ui/Toast";
import { FONT_CSS } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";
import { getCartCount } from "@/data/cart";

/**
 * Wraps every client screen in the mobile viewport shell.
 *
 * Applique le thème publié du restaurant (couleurs + police, éditeur
 * /admin/theme) via des variables CSS : les tokens de lib/theme.ts
 * (colors.brand, gradients…) les consomment, donc tous les écrans client se
 * rethèment d'un coup. Repli Canari si Supabase est injoignable — l'app
 * client doit rester utilisable quoi qu'il arrive.
 */
export default async function ClientLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  // Les deux ensemble : le compteur du panier n'a aucune raison d'attendre la
  // résolution du restaurant.
  const [restaurant, cartCount] = await Promise.all([
    getRestaurant().catch(() => null),
    getCartCount().catch(() => 0),
  ]);
  const themeVars = {
    "--brand": restaurant?.themePrimary ?? "#F4682E",
    "--brand-2": restaurant?.themeSecondary ?? "#F8964F",
    "--font": FONT_CSS[restaurant?.themeFont ?? "Poppins"] ?? FONT_CSS.Poppins,
  } as React.CSSProperties;

  return (
    <PhoneFrame>
      <div style={{ position: "absolute", inset: 0, fontFamily: "var(--font)", ...themeVars }}>
        {/* Fond commun à TOUS les écrans : dégradé du thème + constellation
            dans la couleur du restaurant. Les écrans sont transparents et le
            laissent voir — c'est ce qui rend le motif continu d'un écran à
            l'autre au lieu de repartir de zéro à chaque navigation. */}
        <AppBackdrop />

        {/* Le contenu passe AU-DESSUS du fond. Cette couche reste positionnée :
            les écrans client se placent en `absolute; inset: 0` et ont besoin
            d'un ancêtre positionné qui couvre toute la coque. */}
        <div style={{ position: "absolute", inset: 0, zIndex: 1 }}>
          {/* Service worker : le push ET l'installation en PWA reposent
              dessus. Enregistré avant OneSignal — l'installation doit être
              proposée même là où le push n'existe pas. */}
          <ServiceWorker />
          {/* Push « états de commande » : confirmée → en préparation → servie → payée. */}
          <OneSignalProvider />
          {/* AUCUN RESTAURANT RECONNU — cookie de scan expiré, QR d'un
              établissement supprimé, ouverture directe du domaine. Chaque
              écran client appelle `getRestaurant()` et se serait effondré sur
              une exception. On intercepte ICI, une fois : le convive choisit
              sa maison, et l'app repart avec un contexte complet.

              `children` n'est volontairement PAS rendu : c'est ce qui empêche
              la page dessous de relancer la lecture qui vient d'échouer. */}
          {/* Rafraîchir : geste de haut en bas, ou bouton. Monté ici, dans
              la couche positionnée, et HORS du ternaire — le sélecteur de
              restaurant est justement l'écran où l'on veut réessayer. */}
          <PullToRefresh />

          {!restaurant ? (
            <RestaurantPicker />
          ) : (
            /* Carte seule : le mode descend ici une fois, et tous les écrans
               de commande s'effacent d'eux-mêmes. */
            <MenuOnlyProvider value={restaurant.menuOnly === true} cartCount={cartCount}>
              <ToastProvider>{children}</ToastProvider>
              {/* Le panier, à la place qu'occupait le bouton messages. Monté
                  ici et non écran par écran : le premier écran oublié aurait
                  laissé le convive sans accès à sa commande. */}
              <CartFab />
            </MenuOnlyProvider>
          )}
        </div>
      </div>
    </PhoneFrame>
  );
}
