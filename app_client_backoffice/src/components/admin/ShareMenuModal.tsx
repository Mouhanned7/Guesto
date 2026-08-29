"use client";

import Link from "next/link";
import { useState } from "react";
import QrCode from "@/components/admin/QrCode";
import { colors } from "@/lib/theme";
import { copyText } from "@/lib/clipboard";

/**
 * Fenêtre « Partager le menu » : lien de la table distante (menu consultable
 * et commandable sans être attablé), avec copie en un clic, partage natif
 * (WhatsApp, Instagram… via la feuille de partage du téléphone) et QR
 * téléchargeable pour un flyer ou une vitrine.
 */
export default function ShareMenuModal({
  url,
  restaurantName,
  restaurantLogo,
  restaurantColor,
}: {
  url: string;
  restaurantName: string;
  restaurantLogo: string;
  /** Couleur principale — fond de l'étiquette QR. */
  restaurantColor: string;
}) {
  const [copied, setCopied] = useState(false);

  const copy = async () => {
    if (await copyText(url)) {
      setCopied(true);
      setTimeout(() => setCopied(false), 2200);
    }
  };

  const share = async () => {
    if (!navigator.share) return copy();
    try {
      await navigator.share({ title: `Menu — ${restaurantName}`, url });
    } catch {
      // Partage annulé par l'utilisateur — rien à faire.
    }
  };

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 70, display: "flex", alignItems: "center", justifyContent: "center" }}>
      <Link href="/admin/tables" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <div style={{ position: "relative", width: 620, maxWidth: "92vw", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, textAlign: "center", fontFamily: "var(--font)" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>Partager le menu</div>
          <Link href="/admin/tables" aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        <div style={{ font: "400 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 8, textAlign: "left" }}>
          Lien du menu <b style={{ color: "#5C5560" }}>sans table</b> — à publier sur vos réseaux, Google Maps ou un
          flyer. Les commandes passées via ce lien arrivent directement sur la table «&nbsp;En ligne&nbsp;».
        </div>

        <div style={{ display: "block", padding: 18, borderRadius: 18, border: "1.5px solid #ECE8E4", marginTop: 18 }}>
          <QrCode
            value={url}
            downloadName="qr-menu-en-ligne"
            title={restaurantName}
            subtitle="Menu en ligne"
            restaurantLogo={restaurantLogo}
            restaurantColor={restaurantColor}
          />
        </div>
        <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 14, wordBreak: "break-all" }}>{url}</div>

        <div style={{ display: "flex", gap: 10, marginTop: 16 }}>
          <button
            type="button"
            onClick={copy}
            style={{ flex: 1, height: 46, borderRadius: 13, border: "1px solid #E4DFDA", cursor: "pointer", background: copied ? "#E7F6EC" : "#fff", color: copied ? colors.success : "#5C5560", font: "600 13px var(--font)" }}
          >
            {copied ? "Lien copié ✓" : "Copier le lien"}
          </button>
          <button
            type="button"
            onClick={share}
            style={{ flex: 1, height: 46, borderRadius: 13, border: "none", cursor: "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
          >
            Partager…
          </button>
        </div>
      </div>
    </div>
  );
}
