import { redirect } from "next/navigation";
import AdminSidebar from "@/components/admin/AdminSidebar";
import AdminShellFrame from "@/components/admin/AdminShellFrame";
import AdminSearch from "@/components/admin/AdminSearch";
import AdminNotifications from "@/components/admin/AdminNotifications";
import RestaurantMark from "@/components/admin/RestaurantMark";
import OneSignalProvider, { PushOptIn } from "@/components/push/OneSignalProvider";
import OrderSounds from "@/components/admin/OrderSounds";
import { getOwner } from "@/data/admin";
import { getNotificationsInit } from "@/data/admin-notifications";
import { getSession } from "@/lib/session";

/** Desktop back-office shell: dark sidebar + light content with a top header. */
export default async function PanelLayout({ children }: { children: React.ReactNode }) {
  // Defense in depth: the proxy already gates /admin/*, but re-verify at render
  // (session valide ET rôle owner). Session et profil owner sont résolus en
  // parallèle — getOwner échoue sans session, d'où le catch → redirect.
  // Session non-owner (ex. client Google) → /admin/acces-refuse et non
  // /admin/login : le proxy renvoie toute session connectée de /admin/login
  // vers /admin, ce qui bouclerait à l'infini.
  const [session, owner] = await Promise.all([
    getSession(),
    getOwner().catch(() => null),
  ]);
  if (!session) redirect("/admin/login");
  if (session.role !== "owner" || !owner) redirect("/admin/acces-refuse");

  // Données initiales de la cloche (notifications de l'owner + tables pour
  // libeller les événements Realtime). getOwner() est mémoïsé → pas de re-fetch.
  const notif = await getNotificationsInit();
  const today = new Date().toLocaleDateString("fr-FR", {
    weekday: "long",
    day: "numeric",
    month: "long",
  });

  return (
    <AdminShellFrame
      title={owner.restaurantName}
      subtitle={today}
      sidebar={<AdminSidebar owner={{ name: owner.name, role: owner.role, logo: owner.restaurantLogo }} />}
      headerRight={
        <>
          {/* Sons du cycle de commande (confirmation demandée, cuisine,
              servie) — actifs sur TOUTES les pages du panel. */}
          <OrderSounds restaurantId={notif.restaurantId} />
          {/* Push : l'owner est alerté même onglet fermé (commande confirmée…). */}
          <OneSignalProvider />
          <span className="admin-hide-sm">
            <PushOptIn label="Activer les alertes" />
          </span>
          <span className="admin-hide-sm">
            <AdminSearch />
          </span>
          <AdminNotifications
            ownerProfileId={notif.ownerProfileId}
            restaurantId={notif.restaurantId}
            initial={notif.notifications}
            tables={notif.tables}
          />
          {/* Identité affichée : le LOGO DU RESTAURANT (pas une photo de compte). */}
          <RestaurantMark logo={owner.restaurantLogo} name={owner.restaurantName} size={42} radius={12} />
        </>
      }
    >
      {children}
    </AdminShellFrame>
  );
}
