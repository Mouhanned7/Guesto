"use client";

import Link from "next/link";
import SubmitButton from "@/components/ui/SubmitButton";
import { usePathname } from "next/navigation";
import type { ReactNode } from "react";
import { logout } from "@/lib/auth-actions";
import RestaurantMark from "@/components/admin/RestaurantMark";

/** `logo` : logo du RESTAURANT — l'identité affichée au propriétaire est
 *  celle de son établissement, pas une photo de compte. */
export type SidebarOwner = { name: string; role: string; logo: string };

const NAV: { href: string; label: string; icon: ReactNode; badge?: string }[] = [
  {
    href: "/admin",
    label: "Dashboard",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <rect x="3" y="3" width="7" height="9" rx="1.5" />
        <rect x="14" y="3" width="7" height="5" rx="1.5" />
        <rect x="14" y="12" width="7" height="9" rx="1.5" />
        <rect x="3" y="16" width="7" height="5" rx="1.5" />
      </svg>
    ),
  },
  {
    href: "/admin/tables",
    // « Tables » tout court : le détail d'une commande s'ouvre désormais dans
    // la page Commandes, cet écran n'est plus que le plan de salle.
    label: "Tables",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <rect x="3" y="3" width="7" height="7" rx="1.5" />
        <rect x="14" y="3" width="7" height="7" rx="1.5" />
        <rect x="3" y="14" width="7" height="7" rx="1.5" />
        <rect x="14" y="14" width="7" height="7" rx="1.5" />
      </svg>
    ),
  },
  {
    href: "/admin/commandes",
    label: "Commandes",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M6 3h12a1 1 0 011 1v17l-3-2-3 2-3-2-3 2V4a1 1 0 011-1z" />
        <path d="M9 8h6M9 12h6" />
      </svg>
    ),
  },
  {
    href: "/admin/messages",
    label: "Messages clients",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M21 11.5a8.4 8.4 0 01-9 8.4 8.5 8.5 0 01-3.8-.9L3 21l1.9-5.2A8.4 8.4 0 013.6 11 8.5 8.5 0 0112 3a8.4 8.4 0 019 8.5z" />
      </svg>
    ),
  },
  {
    href: "/admin/menu",
    label: "Menu",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M4 4h9a3 3 0 013 3v13a2 2 0 00-2-2H4z" />
        <path d="M20 4h-4a3 3 0 00-3 3v13a2 2 0 012-2h5z" />
      </svg>
    ),
  },
  {
    href: "/admin/happy-hour",
    label: "Happy hour",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <circle cx="12" cy="12" r="9" />
        <path d="M12 7v5l3 2" />
      </svg>
    ),
  },
  {
    href: "/admin/caisse",
    label: "Caisse",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <rect x="2.5" y="6" width="19" height="12" rx="2" />
        <circle cx="12" cy="12" r="2.6" />
        <path d="M6 10v4M18 10v4" />
      </svg>
    ),
  },
  {
    href: "/admin/stations",
    label: "Postes",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M6 9V4h12v5" />
        <rect x="3" y="9" width="18" height="8" rx="2" />
        <path d="M7 17h10v3H7z" />
      </svg>
    ),
  },
  {
    href: "/admin/serveurs",
    label: "Serveurs",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <circle cx="9" cy="8" r="3.2" />
        <path d="M3 20a6 6 0 0112 0" />
        <path d="M16 5.5a3 3 0 010 5.5M21 20a6 6 0 00-4-5.6" />
      </svg>
    ),
  },
  {
    href: "/admin/theme",
    // « Paramètres » et non « Thème » : la page ne règle plus seulement les
    // couleurs — elle porte le parcours de commande, la galerie du profil et
    // les liens publics. L'URL reste `/admin/theme` : elle est dans les
    // favoris des restaurateurs, la renommer casserait leurs raccourcis.
    label: "Paramètres",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M12 3s6 6 6 11a6 6 0 01-12 0c0-5 6-11 6-11z" />
      </svg>
    ),
  },
];

const SUPPORT_NAV: { href: string; label: string; icon: ReactNode }[] = [
  {
    href: "/admin/formation",
    label: "Formation",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M12 4L2 9l10 5 10-5z" />
        <path d="M6 11.5V17c0 1.5 2.7 3 6 3s6-1.5 6-3v-5.5" />
      </svg>
    ),
  },
  {
    href: "/admin/contact",
    label: "Contact",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M21 12a8.5 8.5 0 01-12.4 7.5L3 21l1.5-5.6A8.5 8.5 0 1121 12z" />
        <path d="M8 10h8M8 14h5" />
      </svg>
    ),
  },
];

function isActive(path: string, href: string): boolean {
  return href === "/admin" ? path === "/admin" : path.startsWith(href);
}

export default function AdminSidebar({ owner }: { owner: SidebarOwner }) {
  const path = usePathname();

  return (
    <div style={{ width: 248, background: "#17131C", display: "flex", flexDirection: "column", padding: "26px 16px", flex: "none" }}>
      {/* Logo complet, version BLANCHE — la barre est sombre (#17131C), le
          logotype d'origine est noir et y disparaîtrait. Il porte déjà le mot
          « guesto » et sa signature : le monogramme et le texte qui
          l'accompagnaient affichaient la marque trois fois. */}
      <div style={{ padding: "0 10px 10px" }}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          src="/brand/guesto-logo-white.png"
          alt="Guesto"
          style={{ width: "100%", maxWidth: 190, height: "auto", display: "block" }}
        />
      </div>

      <div style={{ font: "600 11px var(--font)", color: "#6b6570", letterSpacing: ".09em", padding: "22px 12px 10px" }}>PILOTAGE</div>

      {NAV.map((item) => {
        const active = isActive(path, item.href);
        return (
          <Link
            key={item.href}
            href={item.href}
            style={{
              display: "flex",
              alignItems: "center",
              gap: 12,
              padding: "11px 14px",
              borderRadius: 13,
              marginTop: item.href === "/admin" ? 0 : 4,
              color: active ? "#fff" : "#B9B2BE",
              background: active ? "#F4682E" : "transparent",
              boxShadow: active ? "0 8px 20px rgba(244,104,46,.35)" : "none",
              font: "600 14px var(--font)",
            }}
          >
            {item.icon}
            {item.label}
            {item.badge && (
              <span style={{ marginLeft: "auto", background: active ? "rgba(255,255,255,.25)" : "#F4682E", color: "#fff", font: "700 10px var(--font)", padding: "2px 7px", borderRadius: 9 }}>
                {item.badge}
              </span>
            )}
          </Link>
        );
      })}

      <div style={{ font: "600 11px var(--font)", color: "#6b6570", letterSpacing: ".09em", padding: "20px 12px 10px" }}>SUPPORT</div>

      {SUPPORT_NAV.map((item) => {
        const active = isActive(path, item.href);
        return (
          <Link
            key={item.href}
            href={item.href}
            style={{
              display: "flex",
              alignItems: "center",
              gap: 12,
              padding: "11px 14px",
              borderRadius: 13,
              marginTop: item.href === "/admin/formation" ? 0 : 4,
              color: active ? "#fff" : "#B9B2BE",
              background: active ? "#F4682E" : "transparent",
              boxShadow: active ? "0 8px 20px rgba(244,104,46,.35)" : "none",
              font: "600 14px var(--font)",
            }}
          >
            {item.icon}
            {item.label}
          </Link>
        );
      })}

      <div style={{ flex: 1 }} />

      <div style={{ display: "flex", alignItems: "center", gap: 11, padding: 12, borderRadius: 14, background: "#211B27" }}>
        <RestaurantMark logo={owner.logo} name={owner.name} size={38} radius={11} />
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ font: "600 13px var(--font)", color: "#fff" }}>{owner.name}</div>
          <div style={{ font: "500 11px var(--font)", color: "#8b8490" }}>{owner.role}</div>
        </div>
        <form action={logout}>
          {/* Confirmation avant de sortir : la caisse tourne toute la soirée
              sur cet écran, et l'icône est à trois pixels du nom du
              restaurant. Se reconnecter en plein service coûte plus cher que
              le clic qu'on ajoute ici. */}
          <SubmitButton
            title="Se déconnecter"
            aria-label="Se déconnecter"
            confirmTitle="Se déconnecter ?"
            confirm="Vous quitterez le back-office. Les commandes en cours ne sont pas affectées — il faudra vous reconnecter pour les suivre."
            confirmLabel="Se déconnecter"
            abortLabel="Rester"
            style={{
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              width: 34,
              height: 34,
              borderRadius: 10,
              border: "none",
              background: "transparent",
              color: "#8b8490",
              cursor: "pointer",
            }}
          >
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <path d="M15 3h4a2 2 0 012 2v14a2 2 0 01-2 2h-4" />
              <path d="M10 17l5-5-5-5M15 12H3" />
            </svg>
          </SubmitButton>
        </form>
      </div>
    </div>
  );
}
