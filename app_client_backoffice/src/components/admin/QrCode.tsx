"use client";

import { useRef, useState } from "react";
import { QRCodeSVG } from "qrcode.react";
import { colors } from "@/lib/theme";

/**
 * Étiquette QR d'une table, prête à imprimer.
 *
 * Mise en page (identique à l'écran et dans le JPEG téléchargé) :
 *
 *     [logo Guesto]   ( SCAN ME )   [logo restaurant]
 *     ┌───────────────────────────────────────────┐
 *     │                                           │
 *     │                  QR CODE                  │
 *     │                                           │
 *     └───────────────────────────────────────────┘
 *                        T 05
 *
 * Le jeton encodé ne transite par aucun service externe : le QR est généré
 * localement et l'export se fait dans le navigateur.
 */

/** Logo Guesto — à déposer dans `public/assets/` (voir README du dossier). */
const GUESTO_LOGO = "/assets/guesto-logo.png";

/**
 * Charge des images en ignorant celles qui échouent.
 *
 * `crossOrigin = "anonymous"` est indispensable pour le logo du restaurant
 * (servi par Supabase Storage) : sans lui le canvas serait « teinté » et
 * `toBlob()` lèverait une SecurityError — tout l'export échouerait. Une image
 * indisponible est simplement omise.
 */
function loadImage(src?: string): Promise<HTMLImageElement | null> {
  if (!src) return Promise.resolve(null);
  return new Promise((resolve) => {
    const img = new Image();
    img.crossOrigin = "anonymous";
    img.onload = () => resolve(img);
    img.onerror = () => resolve(null);
    img.src = src;
  });
}

/** Rectangle à coins arrondis (bulle « SCAN ME »). */
function roundedRect(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  w: number,
  h: number,
  r: number,
) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r);
  ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r);
  ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
  ctx.fill();
}

/** Dessine une image en mode « contain » dans une boîte carrée. */
function drawContain(
  ctx: CanvasRenderingContext2D,
  img: HTMLImageElement,
  x: number,
  y: number,
  box: number,
) {
  const ratio = Math.min(box / img.width, box / img.height);
  const w = img.width * ratio;
  const h = img.height * ratio;
  ctx.drawImage(img, x + (box - w) / 2, y + (box - h) / 2, w, h);
}

export default function QrCode({
  value,
  size = 216,
  downloadName,
  title,
  subtitle,
  restaurantLogo,
}: {
  value: string;
  size?: number;
  downloadName?: string;
  /** Nom du restaurant — repli si aucun logo n'est disponible. */
  title?: string;
  /** Libellé de la table, ex. « Table 5 » → imprimé « T 05 ». */
  subtitle?: string;
  restaurantLogo?: string;
}) {
  const wrapRef = useRef<HTMLDivElement>(null);
  const [busy, setBusy] = useState(false);

  /** « Table 5 » → « T 05 » (format de l'étiquette imprimée). */
  const tableTag = (() => {
    const digits = (subtitle ?? "").match(/\d+/)?.[0];
    return digits ? `T ${digits.padStart(2, "0")}` : (subtitle ?? "");
  })();

  const download = async () => {
    const svg = wrapRef.current?.querySelector("svg");
    if (!svg || busy) return;
    setBusy(true);

    try {
      // ---- Géométrie de l'étiquette (unités logiques, avant mise à l'échelle)
      // L'en-tête est sur DEUX rangées : logos (Guesto / restaurant), puis la
      // bulle « SCAN ME » centrée en dessous — sur une seule rangée, la bulle
      // chevauchait les logos (l'étiquette ne fait que ~284 px de large).
      const PAD = 34;
      const LOGO = 62;
      const BUBBLE_H = 44;
      const HEADER = LOGO + 12 + BUBBLE_H + 18; // logos + bulle + pointe
      const FOOTER = tableTag ? 84 : 0; // libellé de table
      const W = size + PAD * 2;
      const H = PAD + HEADER + size + FOOTER + PAD;

      // Rendu à 4× : un QR de 216 px imprimé tel quel serait flou. À 4×,
      // l'étiquette dépasse 1200 px de côté — nette jusqu'à ~10 cm.
      const SCALE = 4;

      const canvas = document.createElement("canvas");
      canvas.width = W * SCALE;
      canvas.height = H * SCALE;
      const ctx = canvas.getContext("2d");
      if (!ctx) throw new Error("Canvas indisponible");
      ctx.scale(SCALE, SCALE);

      // Le JPEG ne gère pas la transparence : sans ce fond, les zones vides
      // sortiraient en NOIR et le QR serait illisible.
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(0, 0, W, H);

      // ---- QR (converti depuis le SVG affiché) ---------------------------
      const qrUrl = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(
        new XMLSerializer().serializeToString(svg),
      )}`;
      const qrImage = await loadImage(qrUrl);
      if (!qrImage) throw new Error("Rendu du QR impossible");
      ctx.drawImage(qrImage, PAD, PAD + HEADER, size, size);

      // ---- Logos partenaires : Guesto (gauche) + restaurant (droite) -----
      // Dessinés SUR LE CANVAS, pas dans le SVG : un SVG rendu via <img> ne
      // charge aucune image externe (restriction navigateur).
      const [guesto, resto] = await Promise.all([
        loadImage(GUESTO_LOGO),
        loadImage(restaurantLogo),
      ]);
      const logoY = PAD - 6;
      if (guesto) drawContain(ctx, guesto, PAD, logoY, LOGO);
      if (resto) drawContain(ctx, resto, W - PAD - LOGO, logoY, LOGO);

      // ---- Bulle « SCAN ME » — rangée dédiée, sous les logos -------------
      const bubbleW = 138;
      const bubbleX = (W - bubbleW) / 2;
      const bubbleY = logoY + LOGO + 12;
      ctx.fillStyle = "#111111";
      roundedRect(ctx, bubbleX, bubbleY, bubbleW, BUBBLE_H, 14);
      // Pointe de la bulle, vers le QR.
      ctx.beginPath();
      ctx.moveTo(W / 2 - 11, bubbleY + BUBBLE_H - 1);
      ctx.lineTo(W / 2 + 11, bubbleY + BUBBLE_H - 1);
      ctx.lineTo(W / 2, bubbleY + BUBBLE_H + 15);
      ctx.closePath();
      ctx.fill();

      ctx.fillStyle = "#ffffff";
      ctx.font = "700 25px Arial, sans-serif";
      ctx.textAlign = "center";
      ctx.textBaseline = "middle";
      ctx.fillText("SCAN ME", W / 2, bubbleY + BUBBLE_H / 2 + 1);

      // Sans logo de restaurant, on retombe sur son NOM (l'étiquette doit
      // rester identifiable). Largeur bornée : un nom long ne doit pas
      // recouvrir le logo Guesto à gauche.
      if (!resto && title) {
        ctx.fillStyle = "#1A1520";
        ctx.font = "700 15px Arial, sans-serif";
        ctx.textAlign = "right";
        ctx.textBaseline = "middle";
        ctx.fillText(title, W - PAD, logoY + LOGO / 2, W - PAD * 2 - LOGO - 14);
      }

      // ---- Libellé de table ---------------------------------------------
      // Taille ajustée à la largeur : « T 03 » sort en 54 px, mais un libellé
      // long (« Menu en ligne ») descend jusqu'à tenir dans l'étiquette.
      if (tableTag) {
        const maxWidth = W - PAD * 2;
        let fontSize = 54;
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        do {
          ctx.font = `800 ${fontSize}px Arial, sans-serif`;
          if (ctx.measureText(tableTag).width <= maxWidth) break;
          fontSize -= 2;
        } while (fontSize > 18);
        ctx.fillStyle = "#111111";
        ctx.fillText(tableTag, W / 2, PAD + HEADER + size + FOOTER / 2 + 4);
      }

      const blob = await new Promise<Blob | null>((resolve) =>
        canvas.toBlob(resolve, "image/jpeg", 0.95),
      );
      if (!blob) throw new Error("Export impossible");

      const link = document.createElement("a");
      link.href = URL.createObjectURL(blob);
      link.download = `${downloadName ?? "qr-table"}.jpg`;
      link.click();
      URL.revokeObjectURL(link.href);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 14 }}>
      {/* Aperçu à l'écran — même composition que le fichier imprimé :
          logos sur une rangée, bulle « SCAN ME » en dessous. */}
      <div style={{ width: "100%", display: "flex", flexDirection: "column", alignItems: "center", gap: 10 }}>
        <div style={{ width: "100%", display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10 }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={GUESTO_LOGO} alt="Guesto" style={{ width: 46, height: 40, objectFit: "contain" }} />
          {restaurantLogo ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img src={restaurantLogo} alt={title ?? "Restaurant"} style={{ width: 46, height: 40, objectFit: "contain" }} />
          ) : (
            <span style={{ font: "700 12px var(--font)", color: colors.ink, maxWidth: 120, textAlign: "right" }}>{title}</span>
          )}
        </div>
        <span style={{ position: "relative", background: "#111", color: "#fff", font: "700 12px var(--font)", padding: "8px 16px", borderRadius: 11, letterSpacing: ".04em" }}>
          SCAN ME
        </span>
      </div>

      <div ref={wrapRef} style={{ lineHeight: 0 }}>
        <QRCodeSVG value={value} size={size} marginSize={2} bgColor="#FFFFFF" fgColor="#111111" level="M" />
      </div>

      {tableTag && (
        <div style={{ font: "800 30px var(--font)", color: "#111", letterSpacing: ".06em" }}>{tableTag}</div>
      )}

      {downloadName && (
        <button
          onClick={download}
          disabled={busy}
          style={{ width: "100%", height: 46, borderRadius: 13, border: "none", cursor: busy ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)", opacity: busy ? 0.7 : 1 }}
        >
          {busy ? "Préparation…" : "Télécharger en JPEG (impression)"}
        </button>
      )}
    </div>
  );
}
