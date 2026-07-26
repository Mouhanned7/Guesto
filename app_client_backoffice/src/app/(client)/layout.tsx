import PhoneFrame from "@/components/device/PhoneFrame";
import OneSignalProvider from "@/components/push/OneSignalProvider";
import { ToastProvider } from "@/components/ui/Toast";
import { FONT_CSS } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";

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
  const restaurant = await getRestaurant().catch(() => null);
  const themeVars = {
    "--brand": restaurant?.themePrimary ?? "#F4682E",
    "--brand-2": restaurant?.themeSecondary ?? "#F8964F",
    "--font": FONT_CSS[restaurant?.themeFont ?? "Poppins"] ?? FONT_CSS.Poppins,
  } as React.CSSProperties;

  return (
    <PhoneFrame>
      <div style={{ position: "absolute", inset: 0, fontFamily: "var(--font)", ...themeVars }}>
        {/* Push « états de commande » : confirmée → en préparation → servie → payée. */}
        <OneSignalProvider />
        <ToastProvider>{children}</ToastProvider>
      </div>
    </PhoneFrame>
  );
}
