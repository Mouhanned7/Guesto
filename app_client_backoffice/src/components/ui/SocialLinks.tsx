import type { ReactNode } from "react";

/**
 * Boutons vers les plateformes publiques du restaurant (Google Maps,
 * Instagram, Facebook) — renseignées par l'équipe Guesto (superadmin →
 * Modifier l'identité). Chaque bouton n'apparaît que si son lien existe ;
 * rien du tout si aucun n'est renseigné.
 *
 * Sans hook ni état : utilisable depuis les Server Components (profil du
 * restaurant) comme depuis les composants client (notation, pop-up d'avis).
 * `noopener` : ces liens sortent vers des sites tiers.
 */
export default function SocialLinks({
  googleMapsUrl,
  instagramUrl,
  facebookUrl,
}: {
  googleMapsUrl?: string | null;
  instagramUrl?: string | null;
  facebookUrl?: string | null;
}) {
  if (!googleMapsUrl && !instagramUrl && !facebookUrl) return null;

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
      {googleMapsUrl && (
        <Row
          href={googleMapsUrl}
          bg="#fff"
          color="#1A1520"
          border="#EDEAE6"
          label="Nous noter sur Google"
          sub="30 secondes, ça change tout"
          icon={
            <svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true">
              <path fill="#4285F4" d="M21.6 12.2c0-.7-.06-1.3-.18-1.9H12v3.6h5.4a4.6 4.6 0 0 1-2 3v2.5h3.2c1.9-1.7 3-4.3 3-7.2Z" />
              <path fill="#34A853" d="M12 22c2.7 0 5-.9 6.6-2.4l-3.2-2.5c-.9.6-2 1-3.4 1-2.6 0-4.8-1.7-5.6-4.1H3.1v2.6A10 10 0 0 0 12 22Z" />
              <path fill="#FBBC05" d="M6.4 14c-.2-.6-.3-1.3-.3-2s.1-1.4.3-2V7.4H3.1a10 10 0 0 0 0 9.2L6.4 14Z" />
              <path fill="#EA4335" d="M12 5.9c1.5 0 2.8.5 3.8 1.5l2.8-2.8A10 10 0 0 0 3.1 7.4L6.4 10c.8-2.4 3-4.1 5.6-4.1Z" />
            </svg>
          }
        />
      )}
      {instagramUrl && (
        <Row
          href={instagramUrl}
          bg="linear-gradient(135deg,#F58529,#DD2A7B 55%,#8134AF)"
          color="#fff"
          border="transparent"
          label="Nous suivre sur Instagram"
          sub="Les nouveautés et les offres en avant-première"
          icon={
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.9" aria-hidden="true">
              <rect x="3" y="3" width="18" height="18" rx="5.5" />
              <circle cx="12" cy="12" r="4" />
              <circle cx="17.4" cy="6.6" r="1.1" fill="#fff" stroke="none" />
            </svg>
          }
        />
      )}
      {facebookUrl && (
        <Row
          href={facebookUrl}
          bg="#1877F2"
          color="#fff"
          border="transparent"
          label="Nous suivre sur Facebook"
          sub="Actualités, événements et promotions"
          icon={
            <svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true">
              <path fill="#fff" d="M13.4 21v-8.2h2.8l.4-3.2h-3.2V7.5c0-.9.3-1.6 1.6-1.6h1.7V3.1c-.3 0-1.3-.1-2.5-.1-2.5 0-4.1 1.5-4.1 4.2v2.4H7.3v3.2h2.8V21h3.3Z" />
            </svg>
          }
        />
      )}
    </div>
  );
}

function Row({
  href,
  bg,
  color,
  border,
  label,
  sub,
  icon,
}: {
  href: string;
  bg: string;
  color: string;
  border: string;
  label: string;
  sub: string;
  icon: ReactNode;
}) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      style={{
        display: "flex",
        alignItems: "center",
        gap: 12,
        background: bg,
        border: `1.5px solid ${border}`,
        borderRadius: 16,
        padding: "13px 15px",
        boxShadow: "0 6px 16px rgba(0,0,0,.06)",
        textDecoration: "none",
      }}
    >
      <span style={{ display: "flex", flex: "none" }}>{icon}</span>
      <span style={{ flex: 1, minWidth: 0 }}>
        <span style={{ display: "block", font: "700 13px var(--font)", color }}>{label}</span>
        <span style={{ display: "block", font: "400 11px var(--font)", color, opacity: 0.72, marginTop: 1 }}>{sub}</span>
      </span>
      <span style={{ font: "700 15px var(--font)", color, opacity: 0.6 }}>›</span>
    </a>
  );
}
