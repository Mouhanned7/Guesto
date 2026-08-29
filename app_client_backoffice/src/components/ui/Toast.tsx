"use client";

import Link from "next/link";
import { createContext, useCallback, useContext, useRef, useState } from "react";
import { colors } from "@/lib/theme";

/**
 * Notification légère ("toast") affichée tout en bas de l'écran-téléphone,
 * SOUS le bouton panier flottant.
 * Un seul toast à la fois : un nouvel appel remplace le précédent et relance
 * le minuteur. Peut porter une action (ex. « Voir le panier »).
 *
 * Le provider est monté dans (client)/layout.tsx, donc à l'intérieur du
 * cadre `.device` (position: relative) → le toast est positionné en absolu
 * par rapport au téléphone, pas à la fenêtre.
 */

type ToastOptions = { href?: string; actionLabel?: string };
type ToastData = { id: number; message: string } & ToastOptions;

const ToastContext = createContext<(message: string, options?: ToastOptions) => void>(() => {});

export function useToast() {
  return useContext(ToastContext);
}

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [toast, setToast] = useState<ToastData | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const show = useCallback((message: string, options: ToastOptions = {}) => {
    if (timer.current) clearTimeout(timer.current);
    setToast({ id: Date.now(), message, ...options });
    timer.current = setTimeout(() => setToast(null), 3600);
  }, []);

  return (
    <ToastContext.Provider value={show}>
      {children}
      {toast && (
        <div
          key={toast.id}
          role="status"
          aria-live="polite"
          style={{
            position: "absolute",
            left: 16,
            right: 16,
            // SOUS le bouton panier, et non par-dessus.
            //
            // À 96 px, le toast passait devant lui : le convive lisait « ajouté
            // au panier » en même temps qu'on lui masquait le panier — et son
            // bouton « Voir le panier » se superposait au rond flottant, deux
            // cibles au même endroit. Le bouton est posé à FAB_BAS (76 px) et
            // mesure FAB_TAILLE (58 px) : en s'ancrant à 14 px du bord, le
            // toast reste dessous. ⚠️ Si l'un des deux descend, l'écart se
            // referme — les valeurs vivent dans lib/fab.ts.
            bottom: "calc(14px + env(safe-area-inset-bottom, 0px))",
            zIndex: 90,
            display: "flex",
            alignItems: "center",
            gap: 12,
            padding: "11px 12px 11px 14px",
            borderRadius: 16,
            background: colors.ink,
            color: "#fff",
            boxShadow: "0 16px 34px rgba(23,19,28,.34)",
            animation: "toastIn .28s cubic-bezier(.4,0,.2,1) both",
          }}
        >
          <div
            style={{
              width: 30,
              height: 30,
              borderRadius: 9,
              background: colors.success,
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              flex: "none",
            }}
          >
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round">
              <path d="M20 6 9 17l-5-5" />
            </svg>
          </div>
          <span style={{ flex: 1, font: "600 13px var(--font)", lineHeight: 1.3 }}>{toast.message}</span>
          {toast.href && toast.actionLabel && (
            <Link
              href={toast.href}
              onClick={() => setToast(null)}
              style={{
                flex: "none",
                padding: "8px 13px",
                borderRadius: 12,
                background: colors.brand,
                color: "#fff",
                font: "700 12px var(--font)",
                whiteSpace: "nowrap",
              }}
            >
              {toast.actionLabel}
            </Link>
          )}
        </div>
      )}
    </ToastContext.Provider>
  );
}
