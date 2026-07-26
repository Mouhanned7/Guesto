"use client";

/**
 * Dernier filet de sécurité : une erreur survenue dans le layout RACINE
 * lui-même ne peut pas être interceptée par `error.tsx` (qui vit à
 * l'intérieur de ce layout). Ce fichier remplace alors tout le document —
 * il doit donc fournir ses propres <html> et <body>.
 *
 * Cas rare (police introuvable, thème illisible…), mais sans lui l'écran
 * resterait blanc.
 */
export default function GlobalError({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  return (
    <html lang="fr">
      <body
        style={{
          margin: 0,
          minHeight: "100vh",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          padding: 24,
          background: "#F6F5F4",
          fontFamily: "system-ui, -apple-system, 'Segoe UI', sans-serif",
        }}
      >
        <div style={{ maxWidth: 380, textAlign: "center" }}>
          <div
            style={{
              width: 78,
              height: 78,
              margin: "0 auto 20px",
              borderRadius: 24,
              background: "#fff",
              boxShadow: "0 12px 30px rgba(23,19,28,.10)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              fontSize: 26,
              fontWeight: 800,
              color: "#F4682E",
            }}
          >
            !
          </div>
          <h1 style={{ margin: 0, fontSize: 23, fontWeight: 800, color: "#1A1520" }}>
            Application indisponible
          </h1>
          <p style={{ margin: "10px 0 0", fontSize: 14, lineHeight: 1.6, color: "#8A8288" }}>
            Une erreur inattendue s&apos;est produite. Réessayez dans un instant.
          </p>
          <button
            type="button"
            onClick={reset}
            style={{
              marginTop: 26,
              width: "100%",
              height: 52,
              borderRadius: 26,
              border: "none",
              background: "#F4682E",
              color: "#fff",
              fontSize: 15,
              fontWeight: 700,
              cursor: "pointer",
            }}
          >
            Réessayer
          </button>
        </div>
      </body>
    </html>
  );
}
