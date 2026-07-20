import Link from "next/link";
import { colors } from "@/lib/theme";
import type { ServerProfileData } from "@/data/server-profile";

/**
 * Panneau latéral « CV » d'un serveur (back-office owner) : identité, bloc
 * expérience + établissements traversés, bloc avis clients avec étoiles.
 * Ouvert via ?serveur=<id>, fermé par un lien vers /admin/serveurs.
 *
 * Les étoiles sont dessinées en SVG (fill hexa `colors.star`) — jamais le
 * glyphe ★, pour éviter les caractères manquants selon la police.
 */

const CLOSE_HREF = "/admin/serveurs";

/** Rangée de 5 étoiles SVG, remplies selon la note arrondie. */
function Stars({ value, size = 15 }: { value: number; size?: number }) {
  const filled = Math.round(value);
  return (
    <span style={{ display: "inline-flex", gap: 2, lineHeight: 0 }}>
      {[1, 2, 3, 4, 5].map((i) => (
        <svg key={i} width={size} height={size} viewBox="0 0 24 24" fill={i <= filled ? colors.star : "#E4DFDA"}>
          <path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" />
        </svg>
      ))}
    </span>
  );
}

function SectionTitle({ children }: { children: React.ReactNode }) {
  return (
    <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "24px 0 12px" }}>
      {children}
    </div>
  );
}

export default function ServerProfile({ profile }: { profile: ServerProfileData }) {
  const verified = profile.verificationRaw === "verified" || profile.verificationRaw === "approved";

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 60, display: "flex", justifyContent: "flex-end" }}>
      <Link href={CLOSE_HREF} aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <aside
        className="noscroll"
        style={{ position: "relative", width: 460, maxWidth: "94vw", height: "100%", background: "#fff", boxShadow: "-24px 0 60px rgba(23,19,28,.18)", padding: "26px 26px 34px", overflowY: "auto", fontFamily: "var(--font)" }}
      >
        {/* fermeture */}
        <div style={{ display: "flex", justifyContent: "flex-end" }}>
          <Link href={CLOSE_HREF} aria-label="Fermer" style={{ width: 34, height: 34, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        {/* en-tête identité */}
        <div style={{ display: "flex", alignItems: "center", gap: 16, marginTop: 4 }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={profile.avatar} alt={profile.name} style={{ width: 76, height: 76, borderRadius: 20, objectFit: "cover" }} />
          <div style={{ minWidth: 0 }}>
            <div style={{ font: "700 21px var(--font)", color: "#1A1520" }}>{profile.name}</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 3 }}>ID · {profile.code}</div>
            <div style={{ display: "flex", alignItems: "center", gap: 6, marginTop: 8 }}>
              <span
                style={{
                  display: "inline-flex",
                  alignItems: "center",
                  gap: 5,
                  padding: "4px 10px",
                  borderRadius: 9,
                  background: verified ? "#E7F6EC" : "#FDF3E2",
                  color: verified ? colors.success : colors.amber,
                  font: "600 11px var(--font)",
                }}
              >
                <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke={verified ? colors.success : colors.amber} strokeWidth="2.4">
                  {verified ? <path d="M20 6L9 17l-5-5" /> : <><circle cx="12" cy="12" r="9" /><path d="M12 8v4M12 16h.01" /></>}
                </svg>
                {profile.verificationLabel}
              </span>
            </div>
          </div>
        </div>

        {/* résumé note */}
        <div style={{ display: "flex", alignItems: "center", gap: 12, marginTop: 18, padding: "14px 16px", borderRadius: 14, background: "#F9F7F5" }}>
          <div style={{ font: "800 26px var(--font)", color: "#1A1520" }}>
            {profile.reviewCount ? profile.avgRating.toFixed(1) : "—"}
          </div>
          <div>
            <Stars value={profile.avgRating} />
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 3 }}>
              {profile.reviewCount} avis client{profile.reviewCount > 1 ? "s" : ""}
            </div>
          </div>
        </div>

        {/* expérience */}
        <SectionTitle>EXPÉRIENCE</SectionTitle>
        <div style={{ display: "flex", alignItems: "center", gap: 8, font: "600 14px var(--font)", color: "#1A1520" }}>
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke={colors.amber} strokeWidth="2">
            <rect x="3" y="7" width="18" height="13" rx="2" />
            <path d="M8 7V5a2 2 0 012-2h4a2 2 0 012 2v2" />
          </svg>
          {profile.yearsExperience > 0
            ? `${profile.yearsExperience} an${profile.yearsExperience > 1 ? "s" : ""} d'expérience`
            : "Expérience non renseignée"}
        </div>
        {profile.bio && (
          <p style={{ font: "400 13px/1.6 var(--font)", color: "#5C5560", marginTop: 10 }}>{profile.bio}</p>
        )}

        {/* établissements (CV) */}
        <SectionTitle>ÉTABLISSEMENTS</SectionTitle>
        {profile.establishments.length === 0 && (
          <div style={{ padding: "20px 16px", borderRadius: 14, background: "#F9F7F5", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucun établissement enregistré.
          </div>
        )}
        <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
          {profile.establishments.map((e, i) => (
            <div key={i} style={{ padding: "13px 15px", borderRadius: 14, background: "#F9F7F5", borderLeft: `3px solid ${e.current ? colors.success : "#E4DFDA"}` }}>
              <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10 }}>
                <span style={{ font: "700 14px var(--font)", color: "#1A1520" }}>{e.restaurantName}</span>
                <span style={{ font: "600 11px var(--font)", color: e.current ? colors.success : "#9A9299", whiteSpace: "nowrap" }}>{e.statusLabel}</span>
              </div>
              <div style={{ display: "flex", alignItems: "center", gap: 10, font: "500 12px var(--font)", color: "#9A9299", marginTop: 5 }}>
                <span>{e.period}</span>
                {e.tableCount > 0 && <span>· {e.tableCount} table{e.tableCount > 1 ? "s" : ""}</span>}
              </div>
            </div>
          ))}
        </div>

        {/* avis clients */}
        <SectionTitle>AVIS CLIENTS</SectionTitle>
        {profile.reviews.length === 0 && (
          <div style={{ padding: "20px 16px", borderRadius: 14, background: "#F9F7F5", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucun avis pour le moment.
          </div>
        )}
        <div style={{ display: "flex", flexDirection: "column", gap: 12 }}>
          {profile.reviews.map((r, i) => (
            <div key={i} style={{ padding: "14px 16px", borderRadius: 14, border: "1px solid #F0ECE8" }}>
              <div style={{ display: "flex", alignItems: "center", gap: 11 }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={r.avatar} alt={r.author} style={{ width: 38, height: 38, borderRadius: 12, objectFit: "cover" }} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 8 }}>
                    <span style={{ font: "700 13px var(--font)", color: "#1A1520" }}>{r.author}</span>
                    <span style={{ font: "500 11px var(--font)", color: "#9A9299", whiteSpace: "nowrap" }}>{r.ago}</span>
                  </div>
                  <div style={{ marginTop: 4 }}>
                    <Stars value={r.rating} size={13} />
                  </div>
                </div>
              </div>
              {r.comment && (
                <p style={{ font: "400 13px/1.55 var(--font)", color: "#5C5560", marginTop: 10 }}>{r.comment}</p>
              )}
            </div>
          ))}
        </div>
      </aside>
    </div>
  );
}
