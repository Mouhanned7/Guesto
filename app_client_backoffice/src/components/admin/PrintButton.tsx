"use client";

/** Barre d'outils de la vue imprimable — masquée à l'impression (.no-print). */
export default function PrintButton() {
  return (
    <button
      onClick={() => window.print()}
      style={{ display: "flex", alignItems: "center", gap: 9, padding: "0 20px", height: 46, borderRadius: 13, border: "none", cursor: "pointer", background: "#F4682E", color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
    >
      <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2"><path d="M6 9V3h12v6" /><rect x="4" y="9" width="16" height="8" rx="2" /><path d="M7 17h10v4H7z" /></svg>
      Imprimer / Enregistrer en PDF
    </button>
  );
}
