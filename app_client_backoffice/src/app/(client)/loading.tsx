/**
 * Affiché INSTANTANÉMENT par Next.js pendant qu'une page client charge ses
 * données Supabase (menu, panier…). Supprime l'impression d'écran figé.
 */
export default function ClientLoading() {
  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "#fff",
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        justifyContent: "center",
        gap: 18,
        zIndex: 40,
      }}
    >
      <div
        style={{
          width: 56,
          height: 56,
          borderRadius: 18,
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          fontSize: 28,
          background: "linear-gradient(135deg, #F4682E, #F8964F)",
          boxShadow: "0 10px 26px rgba(244, 104, 46, 0.35)",
          animation: "loaderPulse 1.1s ease-in-out infinite",
        }}
      >
        🍽️
      </div>
      <div
        style={{
          width: 34,
          height: 34,
          borderRadius: "50%",
          border: "3px solid #fbddd0",
          borderTopColor: "#F4682E",
          animation: "loaderSpin 0.8s linear infinite",
        }}
      />
      <p style={{ font: "600 14px var(--font)", color: "var(--ink-soft)" }}>Chargement…</p>
    </div>
  );
}
