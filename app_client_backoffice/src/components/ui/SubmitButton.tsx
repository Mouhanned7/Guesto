"use client";

import { useRef, useState, type CSSProperties, type ReactNode } from "react";
import { useFormStatus } from "react-dom";

/**
 * Bouton de soumission du back-office, avec deux garanties :
 *
 *  1. ÉTAT DE CHARGEMENT automatique — `useFormStatus()` suit le formulaire
 *     parent : pendant l'aller-retour serveur, le bouton affiche un anneau qui
 *     tourne et refuse les clics suivants. Sur une connexion lente, l'owner
 *     voyait un bouton inerte et cliquait plusieurs fois.
 *  2. CONFIRMATION optionnelle (`confirm`) pour les actions destructrices :
 *     la soumission n'a lieu qu'après acceptation explicite.
 *
 * À placer DANS un <form action={…}> (contrainte de `useFormStatus`).
 */
export default function SubmitButton({
  children,
  pendingLabel,
  confirm,
  confirmTitle = "Confirmer",
  confirmLabel = "Supprimer",
  abortLabel = "Annuler",
  danger = false,
  style,
  title,
  "aria-label": ariaLabel,
}: {
  children: ReactNode;
  /** Texte affiché pendant l'envoi (sinon : le libellé normal + anneau). */
  pendingLabel?: string;
  /** Question posée avant d'agir — absent = soumission directe. */
  confirm?: string;
  confirmTitle?: string;
  confirmLabel?: string;
  /**
   * Libellé du bouton qui REFUSE l'action. « Annuler » va de soi… sauf quand
   * l'action elle-même est une annulation : « Annuler / Annuler la commande »
   * serait indéchiffrable. Dans ce cas, passer « Retour ».
   */
  abortLabel?: string;
  danger?: boolean;
  style?: CSSProperties;
  title?: string;
  "aria-label"?: string;
}) {
  const { pending } = useFormStatus();
  const [asking, setAsking] = useState(false);
  const ref = useRef<HTMLButtonElement>(null);

  const spinnerColor = (style?.color as string) ?? "#fff";

  return (
    <>
      <button
        ref={ref}
        type="submit"
        disabled={pending}
        title={title}
        aria-label={ariaLabel}
        aria-busy={pending}
        onClick={(e) => {
          if (!confirm || asking) return;
          // Première pression : on demande d'abord l'accord.
          e.preventDefault();
          setAsking(true);
        }}
        style={{
          display: "inline-flex",
          alignItems: "center",
          justifyContent: "center",
          gap: 8,
          cursor: pending ? "default" : "pointer",
          opacity: pending ? 0.7 : 1,
          transition: "opacity .15s",
          ...style,
        }}
      >
        {pending && (
          <span
            aria-hidden
            style={{
              width: 14,
              height: 14,
              flex: "none",
              borderRadius: "50%",
              border: `2.2px solid color-mix(in srgb, ${spinnerColor} 30%, transparent)`,
              borderTopColor: spinnerColor,
              animation: "loaderSpin .7s linear infinite",
            }}
          />
        )}
        {pending && pendingLabel ? pendingLabel : children}
      </button>

      {asking && confirm && (
        <div
          role="dialog"
          aria-modal="true"
          onClick={() => setAsking(false)}
          style={{ position: "fixed", inset: 0, zIndex: 200, background: "rgba(23,19,28,.42)", display: "flex", alignItems: "center", justifyContent: "center", padding: 20 }}
        >
          <div
            onClick={(e) => e.stopPropagation()}
            style={{ width: 380, maxWidth: "100%", background: "#fff", borderRadius: 20, padding: 24, boxShadow: "0 30px 70px rgba(23,19,28,.3)", fontFamily: "var(--font)", textAlign: "left" }}
          >
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <div style={{ width: 42, height: 42, borderRadius: 13, flex: "none", background: danger ? "#FDECEC" : "#FDF0E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke={danger ? "#D64545" : "#C7841E"} strokeWidth="2">
                  <path d="M12 9v5M12 17.5h.01" />
                  <path d="M10.3 3.9L2.6 17a2 2 0 001.7 3h15.4a2 2 0 001.7-3L13.7 3.9a2 2 0 00-3.4 0z" />
                </svg>
              </div>
              <div style={{ font: "700 16px var(--font)", color: "#1A1520" }}>{confirmTitle}</div>
            </div>

            <div style={{ font: "400 13px/1.6 var(--font)", color: "#5C5560", marginTop: 12 }}>{confirm}</div>

            <div style={{ display: "flex", gap: 10, marginTop: 20 }}>
              <button
                type="button"
                onClick={() => setAsking(false)}
                style={{ flex: 1, height: 44, borderRadius: 12, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: "#5C5560", font: "600 13px var(--font)" }}
              >
                {abortLabel}
              </button>
              <button
                type="button"
                onClick={() => {
                  setAsking(false);
                  // Soumet le formulaire parent au nom de CE bouton : ses
                  // éventuels `name`/`value` sont conservés.
                  ref.current?.form?.requestSubmit(ref.current);
                }}
                style={{ flex: 1, height: 44, borderRadius: 12, border: "none", cursor: "pointer", background: danger ? "#D64545" : "#F4682E", color: "#fff", font: "700 13px var(--font)" }}
              >
                {confirmLabel}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
