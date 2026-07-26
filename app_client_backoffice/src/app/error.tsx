"use client";

import { useEffect } from "react";
import { ErrorLayout } from "./not-found";

/**
 * Écran d'erreur de toute l'application.
 *
 * Sans ce fichier, la moindre exception d'un Server Component (session
 * expirée, base injoignable…) affiche la pile d'erreur brute de Next — au
 * milieu du service, face à un client. On montre à la place un écran sobre
 * avec un bouton « Réessayer ».
 *
 * `reset()` rejoue le rendu du segment fautif : dans le cas fréquent d'une
 * session expirée (le proxy vient de purger le cookie), un simple appui
 * suffit à repartir.
 */
export default function AppError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  useEffect(() => {
    // Visible dans la console du navigateur et les logs serveur — le détail
    // technique ne doit jamais s'afficher à l'écran.
    console.error("[Guesto] Erreur applicative :", error);
  }, [error]);

  const expiredSession = /session expirée|jwt|token|expired/i.test(error.message);

  return (
    <ErrorLayout
      code="!"
      title={expiredSession ? "Session expirée" : "Une erreur est survenue"}
      message={
        expiredSession
          ? "Votre session a expiré. Réessayez : une nouvelle session sera créée automatiquement."
          : "Nous n'avons pas pu afficher cette page. Réessayez, ou revenez au menu."
      }
      action={
        <button
          type="button"
          onClick={reset}
          style={{
            height: 52,
            borderRadius: 26,
            border: "1.5px solid var(--brand, #F4682E)",
            background: "#fff",
            color: "var(--brand, #F4682E)",
            font: "700 15px var(--font, system-ui)",
            cursor: "pointer",
          }}
        >
          Réessayer
        </button>
      }
    />
  );
}
