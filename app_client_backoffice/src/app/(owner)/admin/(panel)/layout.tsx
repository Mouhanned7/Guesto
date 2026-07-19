import { redirect } from "next/navigation";
import AdminSidebar from "@/components/admin/AdminSidebar";
import AdminSearch from "@/components/admin/AdminSearch";
import AdminNotifications from "@/components/admin/AdminNotifications";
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
    <div style={{ display: "flex", height: "100dvh", background: "#F5F3F1", overflow: "hidden", fontFamily: "var(--font)" }}>
      <AdminSidebar owner={{ name: owner.name, role: owner.role, avatar: owner.avatar }} />

      <div style={{ flex: 1, display: "flex", flexDirection: "column", minWidth: 0 }}>
        {/* header */}
        <div style={{ height: 76, background: "#fff", borderBottom: "1px solid #ECE8E4", display: "flex", alignItems: "center", justifyContent: "space-between", padding: "0 32px", flex: "none" }}>
          <div>
            <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>{owner.restaurantName}</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", textTransform: "capitalize" }}>{today}</div>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
            <AdminSearch />
            <AdminNotifications
              ownerProfileId={notif.ownerProfileId}
              restaurantId={notif.restaurantId}
              initial={notif.notifications}
              tables={notif.tables}
            />
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={owner.avatar} alt={owner.name} style={{ width: 42, height: 42, borderRadius: 12, objectFit: "cover" }} />
          </div>
        </div>

        {/* content */}
        <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "26px 32px" }}>
          {children}
        </div>
      </div>
    </div>
  );
}
