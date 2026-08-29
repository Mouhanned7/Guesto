"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import type { ReactNode } from "react";
import { superLogout } from "@/lib/superadmin-actions";
import SubmitButton from "@/components/ui/SubmitButton";

const ACCENT = "#8A4FBE"; // violet Guesto — distingue le superadmin de l'owner

const NAV: { href: string; label: string; icon: ReactNode }[] = [
  {
    href: "/superadmin",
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
    href: "/superadmin/restaurants",
    label: "Restaurants",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M3 10l9-7 9 7" />
        <path d="M5 8.5V21h14V8.5" />
        <path d="M9 21v-6h6v6" />
      </svg>
    ),
  },
  {
    href: "/superadmin/serveurs",
    label: "Serveurs",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <circle cx="9" cy="8" r="3.2" />
        <path d="M3 20a6 6 0 0112 0" />
        <path d="M16 11l2 2 4-4" />
      </svg>
    ),
  },
  {
    href: "/superadmin/abonnements",
    label: "Abonnements",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <rect x="3" y="5" width="18" height="14" rx="2.5" />
        <path d="M3 10h18" />
      </svg>
    ),
  },
  {
    href: "/superadmin/revenus",
    label: "Revenus",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M3 3v18h18" />
        <path d="M7 15l4-5 3 3 5-7" />
      </svg>
    ),
  },
  {
    href: "/superadmin/journal",
    label: "Journal",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <circle cx="12" cy="12" r="8.5" />
        <path d="M12 7.5V12l3 2" />
      </svg>
    ),
  },
  {
    href: "/superadmin/messages",
    label: "Messages",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M21 11.5a8.5 8.5 0 01-12.4 7.5L3 21l2-5.6A8.5 8.5 0 1121 11.5z" />
      </svg>
    ),
  },
];

function isActive(path: string, href: string): boolean {
  return href === "/superadmin" ? path === "/superadmin" : path.startsWith(href);
}

export default function SuperAdminSidebar({ admin }: { admin: { name: string } }) {
  const path = usePathname();

  return (
    <div style={{ width: 248, background: "#17131C", display: "flex", flexDirection: "column", padding: "26px 16px", flex: "none" }}>
      {/* Le monogramme a été retiré : le nom « Guesto » est écrit juste à
          côté, l'icône ne portait aucune information de plus. */}
      <div style={{ padding: "0 10px 8px" }}>
        <span style={{ font: "800 21px var(--font)", color: "#fff" }}>Guesto</span>
        <div style={{ font: "600 10px var(--font)", color: ACCENT, letterSpacing: ".12em" }}>SUPERADMIN</div>
      </div>

      <div style={{ font: "600 11px var(--font)", color: "#6b6570", letterSpacing: ".09em", padding: "22px 12px 10px" }}>PLATEFORME</div>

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
              marginTop: item.href === "/superadmin" ? 0 : 4,
              color: active ? "#fff" : "#B9B2BE",
              background: active ? ACCENT : "transparent",
              boxShadow: active ? "0 8px 20px rgba(138,79,190,.35)" : "none",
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
        {/* Identité de l'équipe : le LOGO GUESTO, pas une photo de compte. */}
        <div style={{ width: 38, height: 38, borderRadius: 11, background: "#fff", flex: "none", display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/brand/guesto-icon.png" alt="Guesto" style={{ width: "100%", height: "100%", objectFit: "contain" }} />
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ font: "600 13px var(--font)", color: "#fff" }}>{admin.name}</div>
          <div style={{ font: "500 11px var(--font)", color: "#8b8490" }}>Équipe Guesto</div>
        </div>
        <form action={superLogout}>
          {/* Une session superadmin ouvre TOUS les restaurants : on ne la
              referme pas d'un clic distrait, et on ne la rouvre pas d'un
              claquement de doigts non plus. */}
          <SubmitButton
            title="Se déconnecter"
            aria-label="Se déconnecter"
            confirmTitle="Quitter le superadmin ?"
            confirm="Vous serez déconnecté de l'espace équipe Guesto. Il faudra vous reconnecter pour revenir."
            confirmLabel="Se déconnecter"
            abortLabel="Rester"
            style={{ display: "flex", alignItems: "center", justifyContent: "center", width: 34, height: 34, borderRadius: 10, border: "none", background: "transparent", color: "#8b8490", cursor: "pointer" }}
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
