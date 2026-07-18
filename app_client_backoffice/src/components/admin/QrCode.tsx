"use client";

import { useRef } from "react";
import { QRCodeSVG } from "qrcode.react";
import { colors } from "@/lib/theme";

/**
 * Rendu SVG du QR d'une table (qrcode.react) + téléchargement local du SVG
 * pour impression — le jeton ne sort jamais vers un service externe.
 */
export default function QrCode({
  value,
  size = 216,
  downloadName,
}: {
  value: string;
  size?: number;
  downloadName?: string;
}) {
  const wrapRef = useRef<HTMLDivElement>(null);

  const download = () => {
    const svg = wrapRef.current?.querySelector("svg");
    if (!svg) return;
    const blob = new Blob([new XMLSerializer().serializeToString(svg)], {
      type: "image/svg+xml",
    });
    const link = document.createElement("a");
    link.href = URL.createObjectURL(blob);
    link.download = `${downloadName ?? "qr-table"}.svg`;
    link.click();
    URL.revokeObjectURL(link.href);
  };

  return (
    <div ref={wrapRef} style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 14 }}>
      <QRCodeSVG value={value} size={size} marginSize={2} bgColor="#FFFFFF" fgColor="#1A1520" level="M" />
      {downloadName && (
        <button
          onClick={download}
          style={{ width: "100%", height: 46, borderRadius: 13, border: "none", cursor: "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
        >
          Télécharger pour impression
        </button>
      )}
    </div>
  );
}
