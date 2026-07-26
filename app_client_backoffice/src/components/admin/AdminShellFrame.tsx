"use client";

import { usePathname } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";

/**
 * Coque responsive partagée par les deux back-offices (Owner + SuperAdmin).
 *
 * Desktop (>1024px) : la sidebar est une colonne fixe de 248px (flux normal).
 * Tablette / mobile (≤1024px) : la sidebar devient un drawer coulissant piloté
 * par le bouton hamburger du header, avec un voile (backdrop) cliquable pour
 * fermer. Le drawer se referme aussi à chaque navigation (changement d'URL).
 *
 * Le positionnement responsive est porté par les classes `.admin-*` de
 * globals.css ; ce composant n'ajoute que l'état d'ouverture et le bouton.
 */
export default function AdminShellFrame({
  sidebar,
  title,
  subtitle,
  headerRight,
  children,
}: {
  sidebar: ReactNode;
  title: string;
  subtitle?: string;
  headerRight?: ReactNode;
  children: ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const pathname = usePathname();

  // Referme le drawer dès qu'on change de page (clic sur un lien de la sidebar).
  useEffect(() => {
    setOpen(false);
  }, [pathname]);

  // Empêche le scroll du contenu derrière le drawer ouvert (mobile).
  useEffect(() => {
    if (!open) return;
    const prev = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      document.body.style.overflow = prev;
    };
  }, [open]);

  return (
    <div className="admin-shell">
      <div
        className="admin-backdrop"
        data-open={open ? "true" : "false"}
        aria-hidden={!open}
        onClick={() => setOpen(false)}
      />

      <div className="admin-drawer" data-open={open ? "true" : "false"}>
        {sidebar}
      </div>

      <div className="admin-main">
        <div className="admin-header">
          <div style={{ display: "flex", alignItems: "center", gap: 12, minWidth: 0 }}>
            <button
              type="button"
              className="admin-burger"
              onClick={() => setOpen(true)}
              aria-label="Ouvrir le menu"
            >
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#1A1520" strokeWidth="2" strokeLinecap="round">
                <path d="M4 6h16M4 12h16M4 18h16" />
              </svg>
            </button>
            <div style={{ minWidth: 0 }}>
              <div style={{ font: "700 20px var(--font)", color: "#1A1520", whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>
                {title}
              </div>
              {subtitle && (
                <div className="admin-header-sub" style={{ font: "500 12px var(--font)", color: "#9A9299", textTransform: "capitalize" }}>
                  {subtitle}
                </div>
              )}
            </div>
          </div>
          {headerRight && <div className="admin-header-right">{headerRight}</div>}
        </div>

        <div className="admin-content noscroll">{children}</div>
      </div>
    </div>
  );
}
