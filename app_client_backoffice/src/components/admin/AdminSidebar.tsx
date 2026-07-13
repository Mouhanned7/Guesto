"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import type { ReactNode } from "react";
import { logout } from "@/lib/auth-actions";

export type SidebarOwner = { name: string; role: string; avatar: string };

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
    href: "/admin/commandes",
    label: "Commandes",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2z" />
        <path d="M8 8h8M8 12h6" />
      </svg>
    ),
  },
  {
    href: "/admin/tables",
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
    label: "Thème",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <path d="M12 3s6 6 6 11a6 6 0 01-12 0c0-5 6-11 6-11z" />
      </svg>
    ),
  },
  {
    href: "/admin/abonnement",
    label: "Abonnement",
    icon: (
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <rect x="3" y="5" width="18" height="14" rx="2.5" />
        <path d="M3 10h18" />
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
      <div style={{ display: "flex", alignItems: "center", gap: 11, padding: "0 10px 8px" }}>
        <div style={{ width: 38, height: 38, borderRadius: 11, background: "#F4682E", display: "flex", alignItems: "center", justifyContent: "center" }}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2">
            <path d="M6 3v7a3 3 0 006 0V3M9 3v18M18 3c-1.5 1-2 3-2 6s.5 4 2 5v7" />
          </svg>
        </div>
        <span style={{ font: "800 21px var(--font)", color: "#fff" }}>Guesto</span>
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

      <div style={{ flex: 1 }} />

      <div style={{ display: "flex", alignItems: "center", gap: 11, padding: 12, borderRadius: 14, background: "#211B27" }}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={owner.avatar} alt={owner.name} style={{ width: 38, height: 38, borderRadius: 11, objectFit: "cover" }} />
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ font: "600 13px var(--font)", color: "#fff" }}>{owner.name}</div>
          <div style={{ font: "500 11px var(--font)", color: "#8b8490" }}>{owner.role}</div>
        </div>
        <form action={logout}>
          <button
            type="submit"
            title="Se déconnecter"
            aria-label="Se déconnecter"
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
          </button>
        </form>
      </div>
    </div>
  );
}
