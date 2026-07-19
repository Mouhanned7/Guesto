import { redirect } from "next/navigation";
import SuperAdminSidebar from "@/components/superadmin/SuperAdminSidebar";
import { getAdminInfo, isBackofficeSchemaReady } from "@/data/superadmin";
import { getAdminSession } from "@/lib/session";

/** Shell du back-office équipe Guesto : sidebar sombre violette + contenu clair. */
export default async function SuperAdminLayout({ children }: { children: React.ReactNode }) {
  // Défense en profondeur : le proxy garde /superadmin/*, on re-vérifie ici
  // la session ET le rôle admin. Les trois vérifications partent en parallèle
  // (getAdminInfo échoue sans session → catch, tranché juste après).
  const [session, schemaReady, admin] = await Promise.all([
    getAdminSession(),
    isBackofficeSchemaReady(),
    getAdminInfo().catch(() => null),
  ]);
  if (!session || !admin) redirect("/superadmin/login");

  // Patch SQL non appliqué → écran d'installation plutôt qu'un crash.
  if (!schemaReady) return <SetupNotice />;
  const today = new Date().toLocaleDateString("fr-FR", {
    weekday: "long",
    day: "numeric",
    month: "long",
  });

  return (
    <div style={{ display: "flex", height: "100dvh", background: "#F5F3F1", overflow: "hidden", fontFamily: "var(--font)" }}>
      <SuperAdminSidebar admin={{ name: admin.name, avatar: admin.avatar }} />

      <div style={{ flex: 1, display: "flex", flexDirection: "column", minWidth: 0 }}>
        {/* header */}
        <div style={{ height: 76, background: "#fff", borderBottom: "1px solid #ECE8E4", display: "flex", alignItems: "center", justifyContent: "space-between", padding: "0 32px", flex: "none" }}>
          <div>
            <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>Plateforme Guesto</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", textTransform: "capitalize" }}>{today}</div>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
            <span style={{ padding: "7px 14px", borderRadius: 11, background: "#F5EEF9", color: "#8A4FBE", font: "600 12px var(--font)" }}>
              Équipe Guesto
            </span>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={admin.avatar} alt={admin.name} style={{ width: 42, height: 42, borderRadius: 12, objectFit: "cover" }} />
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

/** Affiché tant que supabase/backoffice.sql n'a pas été exécuté sur le projet. */
function SetupNotice() {
  const step: React.CSSProperties = { font: "500 14px/1.6 var(--font)", color: "#5C5560" };
  return (
    <div style={{ height: "100dvh", background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", fontFamily: "var(--font)", padding: 24 }}>
      <div style={{ width: 560, maxWidth: "100%", background: "#fff", borderRadius: 24, padding: 40, boxShadow: "0 20px 50px rgba(23,19,28,.08)" }}>
        <div style={{ width: 52, height: 52, borderRadius: 15, background: "#F5EEF9", display: "flex", alignItems: "center", justifyContent: "center", marginBottom: 18 }}>
          <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="#8A4FBE" strokeWidth="1.9">
            <ellipse cx="12" cy="5" rx="8" ry="3" />
            <path d="M4 5v6c0 1.7 3.6 3 8 3s8-1.3 8-3V5" />
            <path d="M4 11v6c0 1.7 3.6 3 8 3s8-1.3 8-3v-6" />
          </svg>
        </div>
        <div style={{ font: "700 22px var(--font)", color: "#1A1520" }}>Base de données à mettre à jour</div>
        <div style={{ font: "400 14px/1.6 var(--font)", color: "#8A8288", marginTop: 8 }}>
          Le superadmin a besoin du patch SQL <b>supabase/backoffice.sql</b> (colonne{" "}
          <code>restaurants.is_active</code>, policies <code>is_admin()</code>, compte équipe Guesto).
        </div>
        <ol style={{ margin: "18px 0 0", paddingLeft: 20, display: "flex", flexDirection: "column", gap: 8 }}>
          <li style={step}>Ouvrez le <b>SQL Editor</b> de votre projet Supabase.</li>
          <li style={step}>Collez le contenu de <code>supabase/backoffice.sql</code> puis <b>Run</b>.</li>
          <li style={step}>Rechargez cette page — le patch est idempotent (ré-exécutable sans risque).</li>
        </ol>
      </div>
    </div>
  );
}
