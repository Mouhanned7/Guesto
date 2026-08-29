import Link from "next/link";
import { getAllServers, getRestaurantOptions, isBackofficeSchemaReady } from "@/data/superadmin";
import { reviewServerIdentity } from "@/lib/superadmin-actions";
import { colors } from "@/lib/theme";
import CreateServerAccount from "@/components/superadmin/CreateServerAccount";
import AccountCredentials from "@/components/superadmin/AccountCredentials";
import ServerAvatar from "@/components/superadmin/ServerAvatar";
import ServerTransfer from "@/components/superadmin/ServerTransfer";

const ACCENT = "#8A4FBE";

const STATUS_FR: Record<string, { label: string; bg: string; fg: string }> = {
  pending: { label: "En attente", bg: "#FDF0E3", fg: "#C7841E" },
  verified: { label: "Vérifiée", bg: "#E7F6EC", fg: "#1F9D5B" },
  rejected: { label: "Refusée", bg: "#FDECEC", fg: "#D64545" },
};

export default async function SuperServersPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const filter = typeof params.statut === "string" ? params.statut : "";

  // Patch SQL absent : le layout affiche l'écran d'installation.
  if (!(await isBackofficeSchemaReady())) return null;

  // Les deux ensemble : la liste des établissements alimente le menu de
  // transfert de chaque fiche.
  const [servers, restaurants] = await Promise.all([getAllServers(), getRestaurantOptions()]);
  const pending = servers.filter((s) => s.verificationStatus === "pending").length;
  const shown = filter ? servers.filter((s) => s.verificationStatus === filter) : servers;

  const chip = (active: boolean): React.CSSProperties => ({
    padding: "9px 15px",
    borderRadius: 12,
    background: active ? "#17131C" : "#fff",
    color: active ? "#fff" : "#5C5560",
    font: "600 12px var(--font)",
    boxShadow: active ? "none" : "0 4px 12px rgba(23,19,28,.05)",
  });

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Serveurs de la plateforme</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        {servers.length} inscrit{servers.length > 1 ? "s" : ""} · {pending} identité{pending > 1 ? "s" : ""} à vérifier
      </div>

      <CreateServerAccount />

      {/* filtres — défilables au pouce sur mobile (.super-scroll-x) */}
      <div className="super-scroll-x" style={{ display: "flex", gap: 10, marginTop: 22 }}>
        <Link href="/superadmin/serveurs" style={chip(!filter)}>Tous</Link>
        <Link href="/superadmin/serveurs?statut=pending" style={chip(filter === "pending")}>En attente{pending ? ` · ${pending}` : ""}</Link>
        <Link href="/superadmin/serveurs?statut=verified" style={chip(filter === "verified")}>Vérifiés</Link>
        <Link href="/superadmin/serveurs?statut=rejected" style={chip(filter === "rejected")}>Refusés</Link>
      </div>

      <div className="super-cards" style={{ display: "grid", gridTemplateColumns: "repeat(2,1fr)", gap: 18, marginTop: 20 }}>
        {shown.map((s) => {
          const st = STATUS_FR[s.verificationStatus] ?? STATUS_FR.pending;
          return (
            <div key={s.id} className="super-card" style={{ background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}>
              <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
                {/* Photo cliquable : par défaut le selfie de vérification,
                    remplaçable par l'équipe Guesto si le cadrage ne convient pas. */}
                <ServerAvatar userId={s.id} avatar={s.avatar} name={s.name} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>{s.name}</div>
                  <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
                    {s.code} · {s.email}
                  </div>
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>
                    {s.years} an{s.years > 1 ? "s" : ""} d&apos;expérience · inscrit le {s.createdAt}
                  </div>
                </div>
                <span style={{ padding: "5px 12px", borderRadius: 11, background: st.bg, color: st.fg, font: "600 11px var(--font)", flex: "none" }}>{st.label}</span>
              </div>

              <div style={{ marginTop: 14, paddingTop: 14, borderTop: "1px solid #F0ECE8", display: "flex", alignItems: "center", gap: 10, flexWrap: "wrap" }}>
                <span style={{ font: "500 11px var(--font)", color: "#9A9299" }}>ÉQUIPES :</span>
                {s.activeTeams.length === 0 && <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>aucune</span>}
                {s.activeTeams.map((t) => (
                  <span key={t} style={{ padding: "4px 10px", borderRadius: 9, background: "#F5EEF9", color: ACCENT, font: "600 11px var(--font)" }}>{t}</span>
                ))}
              </div>

              {/* pièces d'identité envoyées depuis l'App Serveur — à contrôler
                  avant d'approuver (CIN recto/verso + selfie). */}
              <div style={{ marginTop: 12, display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}>
                <span style={{ font: "500 11px var(--font)", color: "#9A9299" }}>PIÈCES :</span>
                {([
                  ["CIN recto", s.idCardUrl],
                  ["CIN verso", s.idCardBackUrl],
                  ["Selfie", s.selfieUrl],
                ] as const).map(([label, url]) =>
                  url ? (
                    <a
                      key={label}
                      href={url}
                      target="_blank"
                      rel="noreferrer"
                      style={{ padding: "5px 11px", borderRadius: 9, background: "#F5EEF9", color: ACCENT, font: "600 11px var(--font)" }}
                    >
                      {label} ↗
                    </a>
                  ) : (
                    <span
                      key={label}
                      style={{ padding: "5px 11px", borderRadius: 9, background: "#F5F3F1", color: "#B0A8AE", font: "600 11px var(--font)" }}
                    >
                      {label} — manquant
                    </span>
                  ),
                )}
              </div>

              {s.verificationStatus === "pending" && (
                <div className="super-actions" style={{ display: "flex", gap: 10, marginTop: 14 }}>
                  <form action={reviewServerIdentity} style={{ flex: 1, display: "flex" }}>
                    <input type="hidden" name="id" value={s.id} />
                    <input type="hidden" name="decision" value="verified" />
                    <button type="submit" style={{ flex: 1, height: 42, borderRadius: 12, border: "none", cursor: "pointer", background: colors.success, color: "#fff", font: "700 13px var(--font)" }}>
                      Approuver l&apos;identité
                    </button>
                  </form>
                  <form action={reviewServerIdentity} style={{ flex: 1, display: "flex" }}>
                    <input type="hidden" name="id" value={s.id} />
                    <input type="hidden" name="decision" value="rejected" />
                    <button type="submit" style={{ flex: 1, height: 42, borderRadius: 12, border: `1px solid ${colors.danger}44`, cursor: "pointer", background: "#fff", color: colors.danger, font: "600 13px var(--font)" }}>
                      Refuser
                    </button>
                  </form>
                </div>
              )}
              {s.verificationStatus === "rejected" && (
                <form action={reviewServerIdentity} style={{ marginTop: 14 }}>
                  <input type="hidden" name="id" value={s.id} />
                  <input type="hidden" name="decision" value="verified" />
                  <button type="submit" style={{ width: "100%", height: 42, borderRadius: 12, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: "#5C5560", font: "600 13px var(--font)" }}>
                    Ré-examiner et approuver
                  </button>
                </form>
              )}

              <AccountCredentials userId={s.id} email={s.email} kind="server" label={s.name} />

              {/* Muter le serveur : le chemin normal reste l'invitation par
                  l'owner, celui-ci sert quand ce chemin est bloqué. */}
              <ServerTransfer
                serverId={s.id}
                serverName={s.name}
                currentTeams={s.activeTeams}
                currentIds={s.activeTeamIds}
                restaurants={restaurants}
              />
            </div>
          );
        })}
        {shown.length === 0 && (
          <div style={{ padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center", gridColumn: "1 / -1" }}>
            Aucun serveur dans cette catégorie.
          </div>
        )}
      </div>
    </div>
  );
}
