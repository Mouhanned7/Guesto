import { redirect } from "next/navigation";
import AdminSidebar from "@/components/admin/AdminSidebar";
import { getOwner } from "@/data/admin";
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
            <div style={{ width: 260, height: 42, background: "#F5F3F1", borderRadius: 12, display: "flex", alignItems: "center", gap: 10, padding: "0 14px" }}>
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#B0A8AE" strokeWidth="1.9">
                <circle cx="11" cy="11" r="7" />
                <path d="M21 21l-4-4" />
              </svg>
              <span style={{ font: "500 13px var(--font)", color: "#B0A8AE" }}>Rechercher…</span>
            </div>
            <div style={{ position: "relative", width: 42, height: 42, borderRadius: 12, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
              <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="1.9">
                <path d="M18 8a6 6 0 00-12 0c0 7-3 9-3 9h18s-3-2-3-9" />
                <path d="M13.7 21a2 2 0 01-3.4 0" />
              </svg>
              <span style={{ position: "absolute", top: 9, right: 10, width: 8, height: 8, borderRadius: "50%", background: "#F4682E" }} />
            </div>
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
