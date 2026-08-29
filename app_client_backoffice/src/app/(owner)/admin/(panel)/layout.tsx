import { redirect } from "next/navigation";
import AdminSidebar from "@/components/admin/AdminSidebar";
import AdminShellFrame from "@/components/admin/AdminShellFrame";
import AdminSearch from "@/components/admin/AdminSearch";
import AdminNotifications from "@/components/admin/AdminNotifications";
import RestaurantMark from "@/components/admin/RestaurantMark";
import OneSignalProvider, { PushOptIn } from "@/components/push/OneSignalProvider";
import OrderSounds from "@/components/admin/OrderSounds";
import ConfirmedOrderPopup from "@/components/admin/ConfirmedOrderPopup";
import ActionProgress from "@/components/admin/ActionProgress";
import { getOwner, getOrderWorkflow, FULL_WORKFLOW } from "@/data/admin";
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
  // Les trois lectures partent ENSEMBLE. Enchaînées, elles ajoutaient un
  // aller-retour Supabase (250-400 ms depuis la salle) à chaque rendu du
  // panel — c'est-à-dire à chaque navigation ET après chaque action, puisque
  // `revalidatePath` refait rendre le layout.
  //
  // `getOwner()` est mémoïsé par requête : `getNotificationsInit()`, qui
  // l'appelle aussi, ne le refait pas.
  const [session, owner, notif, workflow] = await Promise.all([
    getSession(),
    getOwner().catch(() => null),
    getNotificationsInit().catch(() => null),
    // Parcours de commande : le pop-up « commande confirmée » ne doit pas
    // proposer une étape que ce restaurant a retirée.
    getOrderWorkflow().catch(() => FULL_WORKFLOW),
  ]);
  if (!session) redirect("/admin/login");
  if (session.role !== "owner" || !owner || !notif) redirect("/admin/acces-refuse");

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
          {/* Fil de progression : chaque clic qui déclenche un aller-retour
              serveur s'annonce tout de suite (posé une fois pour tout le
              panel — aucun bouton à modifier). */}
          {/* `renderId` daté à CHAQUE rendu serveur du panel : c'est ce qui
              dit au fil de progression que l'action est revenue. Sans lui, une
              Server Action ne changeant ni l'URL ni les paramètres le laissait
              tourner dans le vide. */}
          <ActionProgress renderId={String(Date.now())} />
          {/* Sons du cycle de commande (confirmation demandée, cuisine,
              servie) — actifs sur TOUTES les pages du panel. */}
          <OrderSounds restaurantId={notif.restaurantId} />
          {/* Pop-up « commande confirmée » : le détail s'ouvre dès qu'un
              serveur confirme en salle — préparation, fiche, ou fermer. */}
          <ConfirmedOrderPopup restaurantId={notif.restaurantId} workflow={workflow} />
          {/* Push : l'owner est alerté même onglet fermé (commande confirmée…). */}
          <OneSignalProvider />
          <span className="admin-hide-sm">
            <PushOptIn label="Activer les alertes" />
          </span>
          {/* Plus de `admin-hide-sm` : la recherche gère elle-même le petit
              écran (loupe → champ pleine largeur). Masquée ici, elle
              disparaissait de toutes les tablettes. */}
          <AdminSearch />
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
