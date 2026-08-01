import { redirect } from "next/navigation";
import SuperAdminSidebar from "@/components/superadmin/SuperAdminSidebar";
import AdminShellFrame from "@/components/admin/AdminShellFrame";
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
    <AdminShellFrame
      title="Plateforme Guesto"
      subtitle={today}
      sidebar={<SuperAdminSidebar admin={{ name: admin.name }} />}
      headerRight={
        <>
          <span className="admin-hide-sm" style={{ padding: "7px 14px", borderRadius: 11, background: "#F5EEF9", color: "#8A4FBE", font: "600 12px var(--font)", whiteSpace: "nowrap" }}>
            Équipe Guesto
          </span>
          {/* Logo Guesto en identité d'équipe (pas de photo de compte). */}
          <div style={{ width: 42, height: 42, borderRadius: 12, background: "#fff", flex: "none", display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden", boxShadow: "0 3px 10px rgba(23,19,28,.08)" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src="/brand/guesto-icon.png" alt="Guesto" style={{ width: "100%", height: "100%", objectFit: "contain" }} />
          </div>
        </>
      }
    >
      {children}
    </AdminShellFrame>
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
