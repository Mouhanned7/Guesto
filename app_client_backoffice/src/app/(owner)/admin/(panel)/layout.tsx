import { redirect } from "next/navigation";
import AdminSidebar from "@/components/admin/AdminSidebar";
import AdminShellFrame from "@/components/admin/AdminShellFrame";
import AdminSearch from "@/components/admin/AdminSearch";
import AdminNotifications from "@/components/admin/AdminNotifications";
import OneSignalProvider, { PushOptIn } from "@/components/push/OneSignalProvider";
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
      sidebar={<AdminSidebar owner={{ name: owner.name, role: owner.role, avatar: owner.avatar }} />}
      headerRight={
        <>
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
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={owner.avatar} alt={owner.name} style={{ width: 42, height: 42, borderRadius: 12, objectFit: "cover", flex: "none" }} />
        </>
      }
    >
      {children}
    </AdminShellFrame>
  );
}
