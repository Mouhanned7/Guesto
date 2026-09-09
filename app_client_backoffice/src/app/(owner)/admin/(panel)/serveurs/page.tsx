import Link from "next/link";
import RealtimeRefresher from "@/components/admin/RealtimeRefresher";
import ServerProfile from "@/components/admin/ServerProfile";
import ServerPin from "@/components/admin/ServerPin";
import { colors } from "@/lib/theme";
import { getAdminServers, getAdminTables, type AdminServer, type AdminTable } from "@/data/admin";
import { getServerProfile } from "@/data/server-profile";
import { assignTables, removeServerLink } from "@/lib/admin-actions";
import SubmitButton from "@/components/ui/SubmitButton";

export default async function ServersPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const assignLinkId = typeof params.assigner === "string" ? params.assigner : "";
  const serverId = typeof params.serveur === "string" ? params.serveur : "";
  const pinServerId = typeof params.pin === "string" ? params.pin : "";

  const [servers, tables, profile] = await Promise.all([
    getAdminServers(),
    getAdminTables(),
    serverId ? getServerProfile(serverId) : Promise.resolve(null),
  ]);
  const activeCount = servers.filter((s) => s.status === "actif").length;
  const assigning = assignLinkId ? servers.find((s) => s.linkId === assignLinkId) ?? null : null;
  const pinFor = pinServerId ? servers.find((s) => s.id === pinServerId) ?? null : null;

  return (
    <div>
      <RealtimeRefresher table="server_restaurant_links" />
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Serveurs</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {activeCount} serveur{activeCount > 1 ? "s" : ""} actif{activeCount > 1 ? "s" : ""}
          </div>
        </div>
        <Link href="/admin/serveurs/ajouter" style={{ display: "flex", alignItems: "center", gap: 9, padding: "0 18px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
          Ajouter un serveur
        </Link>
      </div>

      <div className="admin-team-grid" style={{ display: "grid", gridTemplateColumns: "repeat(3,minmax(0,1fr))", gap: 18, marginTop: 24 }}>
        {servers.map((s) => (
          <div key={s.id} style={{ background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)", opacity: s.status === "actif" ? 1 : 0.75 }}>
            <Link href={`/admin/serveurs?serveur=${s.id}`} title="Voir le profil et les avis" style={{ display: "flex", alignItems: "center", gap: 14 }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img loading="lazy" decoding="async" src={s.avatar} alt={s.name} style={{ width: 58, height: 58, borderRadius: 16, objectFit: "cover" }} />
              <div>
                <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{s.name}</div>
                <div style={{ display: "flex", alignItems: "center", gap: 4, marginTop: 3 }}>
                  <svg width="14" height="14" viewBox="0 0 24 24" fill={colors.star}><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>
                  <span style={{ font: "600 13px var(--font)", color: "#1A1520" }}>{s.rating ? s.rating.toFixed(1) : "—"}</span>
                  <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>· {s.orders} cmd</span>
                </div>
                <div style={{ font: "600 11px var(--font)", color: s.status === "actif" ? colors.success : colors.amber, marginTop: 3 }}>
                  {s.status === "actif" ? "● Actif" : "● Invitation envoyée"} · {s.code}
                </div>
              </div>
            </Link>
            <div style={{ marginTop: 16, paddingTop: 16, borderTop: "1px solid #F0ECE8" }}>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginBottom: 8 }}>TABLES ASSIGNÉES</div>
              <div style={{ display: "flex", gap: 6, flexWrap: "wrap" }}>
                {s.tables.length === 0 && (
                  <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>Aucune table assignée</span>
                )}
                {s.tables.map((t) => (
                  <span key={t} style={{ padding: "5px 11px", borderRadius: 9, background: "#FCEAE2", color: colors.brand, font: "600 11px var(--font)" }}>{t}</span>
                ))}
              </div>
            </div>
            <div style={{ display: "flex", gap: 9, marginTop: 16 }}>
              {s.status === "actif" && (
                <Link href={`/admin/serveurs?assigner=${s.linkId}`} style={{ flex: 1, height: 40, borderRadius: 11, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 12px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}>
                  Assigner les tables
                </Link>
              )}
              {/* CODE DE CAISSE. Le point orange signale l'absence de code :
                  sans lui, tous les actes de ce serveur à la caisse sont
                  attribués au patron, et le rapport Z ne désigne personne. */}
              {s.status === "actif" && (
                <Link
                  href={`/admin/serveurs?pin=${s.id}`}
                  title={s.hasPin ? "Remplacer le code de caisse" : "Aucun code de caisse — les actes seront attribués au patron"}
                  style={{ flex: 1, height: 40, borderRadius: 11, border: `1px solid ${s.hasPin ? "#E4DFDA" : `${colors.brand}55`}`, background: "#fff", color: s.hasPin ? "#5C5560" : colors.brand, font: "600 12px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", gap: 7 }}
                >
                  {!s.hasPin && (
                    <span style={{ width: 7, height: 7, borderRadius: "50%", background: colors.brand, flex: "none" }} />
                  )}
                  Code caisse
                </Link>
              )}
              <form action={removeServerLink} style={{ flex: 1, display: "flex" }}>
                <input type="hidden" name="linkId" value={s.linkId} />
                <SubmitButton
                  danger
                  confirmLabel={s.status === "actif" ? "Retirer" : "Annuler l'invitation"}
                  confirmTitle={s.status === "actif" ? `Retirer ${s.name} de l'équipe ?` : `Annuler l'invitation de ${s.name} ?`}
                  confirm={
                    s.status === "actif"
                      ? "Ce serveur ne recevra plus les commandes de vos tables et perdra l'accès à votre restaurant. Vous pourrez le réinviter avec son identifiant."
                      : "L'invitation sera retirée. Vous pourrez en envoyer une nouvelle à tout moment."
                  }
                  style={{ flex: 1, height: 40, borderRadius: 11, border: `1px solid ${colors.danger}33`, background: "#fff", color: colors.danger, font: "600 12px var(--font)" }}
                >
                  {s.status === "actif" ? "Retirer de l'équipe" : "Annuler l'invitation"}
                </SubmitButton>
              </form>
            </div>
          </div>
        ))}

        <Link href="/admin/serveurs/ajouter" style={{ border: "2px dashed #D8D1CB", borderRadius: 18, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9, minHeight: 180 }}>
          <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
          </div>
          <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Ajouter un serveur</span>
        </Link>
      </div>

      {assigning && <AssignTablesModal server={assigning} tables={tables} servers={servers} />}
      {pinFor && <ServerPin serverId={pinFor.id} nom={pinFor.name} aDejaUnCode={pinFor.hasPin} />}
      {profile && <ServerProfile profile={profile} />}
    </div>
  );
}

/** Assignation des tables au serveur — remplace l'assignation existante.
 *  Les tables déjà assignées à un autre serveur sont signalées. */
function AssignTablesModal({
  server,
  tables,
  servers,
}: {
  server: AdminServer;
  tables: AdminTable[];
  servers: AdminServer[];
}) {
  const takenBy = new Map<string, string>();
  for (const s of servers) {
    if (s.linkId === server.linkId) continue;
    for (const id of s.assignedTableIds) takenBy.set(id, s.name.split(" ")[0]);
  }

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 70, display: "flex", alignItems: "center", justifyContent: "center" }}>
      <Link href="/admin/serveurs" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      {/* `maxHeight` + zone de tables DÉFILANTE : sur un téléphone, dix tables
          empilées poussaient le bouton d'enregistrement hors de l'écran. */}
      <div style={{ position: "relative", width: 430, maxWidth: "92vw", maxHeight: "86dvh", display: "flex", flexDirection: "column", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 24, fontFamily: "var(--font)" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>Tables de {server.name.split(" ")[0]}</div>
          <Link href="/admin/serveurs" aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>
        <div style={{ font: "400 13px/1.55 var(--font)", color: "#9A9299", marginTop: 6 }}>
          Les commandes de ces tables lui seront envoyées en temps réel.
        </div>

        {/* `flexWrap: nowrap` EXPLICITE : la règle mobile générique pose
            `flex-wrap: wrap` sur tous les formulaires — en colonne à hauteur
            bornée, le bouton « débordait » alors dans une 2e colonne à droite. */}
        <form action={assignTables} style={{ display: "flex", flexDirection: "column", flexWrap: "nowrap", minHeight: 0, flex: 1 }}>
          <input type="hidden" name="linkId" value={server.linkId} />
          <div className="admin-tables-grid noscroll" style={{ display: "grid", gridTemplateColumns: "repeat(3,minmax(0,1fr))", gap: 10, marginTop: 18, overflowY: "auto", minHeight: 0, flex: 1 }}>
            {tables.map((t) => {
              const takenLabel = takenBy.get(t.id);
              const checked = server.assignedTableIds.includes(t.id);
              return (
                <label
                  key={t.id}
                  style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 4, padding: "12px 8px", borderRadius: 13, border: "1.5px solid #ECE8E4", cursor: "pointer", background: "#fff" }}
                >
                  <span style={{ display: "flex", alignItems: "center", gap: 7 }}>
                    <input type="checkbox" name="tables" value={t.id} defaultChecked={checked} style={{ accentColor: colors.brand, width: 15, height: 15 }} />
                    <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{t.label}</span>
                  </span>
                  <span style={{ font: "500 10px var(--font)", color: takenLabel ? colors.amber : "#9A9299" }}>
                    {takenLabel ? `→ ${takenLabel}` : "Non assignée"}
                  </span>
                </label>
              );
            })}
          </div>

          {/* `flex: none` : le bouton reste TOUJOURS visible sous la zone
              défilante, quelle que soit la hauteur de l'écran. */}
          <button type="submit" style={{ flex: "none", width: "100%", height: 48, marginTop: 16, borderRadius: 13, border: "none", cursor: "pointer", background: colors.brand, color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
            Enregistrer l&apos;assignation
          </button>
        </form>
      </div>
    </div>
  );
}
