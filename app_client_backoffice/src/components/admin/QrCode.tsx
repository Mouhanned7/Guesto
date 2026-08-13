"use client";

import { useRef, useState } from "react";
import { QRCodeSVG } from "qrcode.react";
import { colors } from "@/lib/theme";

/**
 * Étiquette QR d'une table, prête à imprimer — design « carte jaune » :
 *
 *     ╭─────────────────────────────╮
 *     │         ◠ encoche           │   fond jaune, coins arrondis
 *     │      ╭─────────╮            │
 *     │      │  [logo] │            │   dôme blanc (demi-cercle) fusionné
 *     │   ┌──┴─────────┴────────┐   │   avec le panneau du QR
 *     │   │       QR CODE       │   │   panneau blanc arrondi
 *     │   └─────────────────────┘   │
 *     │        Scan to order        │   serif, gras
 *     │  ╭───────────────────────╮  │
 *     │  │ [guesto]     Table 06 │  │   pastille blanche
 *     │  ╰───────────────────────╯  │
 *     ╰─────────────────────────────╯
 *
 * Le jeton encodé ne transite par aucun service externe : le QR est généré
 * localement et l'export se fait dans le navigateur.
 */

/** Logo Guesto officiel (pastille basse de l'étiquette). */
const GUESTO_LOGO = "/brand/guesto-logo.png";

/** Jaune de fond de l'étiquette (design de référence). */
const CARD_BG = "#FCD75A";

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

/** Rectangle à coins arrondis. */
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

/** Dessine une image en mode « contain » dans une boîte. */
function drawContain(
  ctx: CanvasRenderingContext2D,
  img: HTMLImageElement,
  x: number,
  y: number,
  boxW: number,
  boxH: number,
) {
  const ratio = Math.min(boxW / img.width, boxH / img.height);
  const w = img.width * ratio;
  const h = img.height * ratio;
  ctx.drawImage(img, x + (boxW - w) / 2, y + (boxH - h) / 2, w, h);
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
  /** Nom du restaurant — affiché en tête (repli si aucun logo). */
  title?: string;
  /** Libellé de la table, ex. « Table 5 » → imprimé « Table 05 ». */
  subtitle?: string;
  restaurantLogo?: string;
}) {
  const wrapRef = useRef<HTMLDivElement>(null);
  const [busy, setBusy] = useState(false);

  /** « Table 5 » → « Table 05 » (format de l'étiquette, cf. design). */
  const tableTag = (() => {
    const digits = (subtitle ?? "").match(/\d+/)?.[0];
    return digits ? `Table ${digits.padStart(2, "0")}` : (subtitle ?? "");
  })();

  const download = async () => {
    const svg = wrapRef.current?.querySelector("svg");
    if (!svg || busy) return;
    setBusy(true);

    try {
      // ---- Géométrie (unités logiques, avant mise à l'échelle) -----------
      const PAD = 40; // marge intérieure de la carte jaune
      const QR_INSET = 20; // marge blanche autour du QR
      const SCAN_H = 74; // « Scan to order »
      const PILL_H = 66; // pastille guesto + table
      const panelW = size + QR_INSET * 2;
      // Dôme : demi-cercle blanc posé sur le panneau du QR, qui abrite le
      // logo du restaurant (proportions du design de référence).
      const DOME_R = Math.round(panelW * 0.42);
      const TOP = 18; // jaune visible au-dessus du dôme
      const W = panelW + PAD * 2;
      const panelY = TOP + DOME_R;
      // Marge basse volontairement COURTE (pas le PAD latéral) : la pastille
      // « Table » doit terminer la carte, sans bande jaune vide en dessous.
      const H = panelY + panelW + SCAN_H + PILL_H + 18;

      // Rendu à 4× : un QR de 216 px imprimé tel quel serait flou. À 4×,
      // l'étiquette dépasse 1200 px de côté — nette jusqu'à ~10 cm.
      const SCALE = 4;

      const canvas = document.createElement("canvas");
      canvas.width = W * SCALE;
      canvas.height = H * SCALE;
      const ctx = canvas.getContext("2d");
      if (!ctx) throw new Error("Canvas indisponible");
      ctx.scale(SCALE, SCALE);

      // Fond blanc (le JPEG ne gère pas la transparence), puis la carte
      // jaune à coins arrondis par-dessus.
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(0, 0, W, H);
      ctx.fillStyle = CARD_BG;
      roundedRect(ctx, 0, 0, W, H, 34);

      // ---- Panneau blanc + dôme : UNE seule forme, avec un fin liseré ----
      const cx = W / 2;
      const r2 = 26; // rayon des coins du panneau
      const x0 = PAD;
      ctx.beginPath();
      ctx.moveTo(x0 + r2, panelY);
      ctx.lineTo(cx - DOME_R, panelY);
      // Demi-cercle du dôme, de gauche à droite en passant par le sommet.
      ctx.arc(cx, panelY, DOME_R, Math.PI, Math.PI * 2, false);
      ctx.lineTo(x0 + panelW - r2, panelY);
      ctx.arcTo(x0 + panelW, panelY, x0 + panelW, panelY + panelW, r2);
      ctx.arcTo(x0 + panelW, panelY + panelW, x0, panelY + panelW, r2);
      ctx.arcTo(x0, panelY + panelW, x0, panelY, r2);
      ctx.arcTo(x0, panelY, x0 + r2, panelY, r2);
      ctx.closePath();
      ctx.fillStyle = "#ffffff";
      ctx.fill();
      ctx.strokeStyle = "#151515";
      ctx.lineWidth = 1.4;
      ctx.stroke();

      // Encoche au sommet du dôme (petit demi-cercle jaune, cf. design).
      ctx.beginPath();
      ctx.arc(cx, panelY - DOME_R, 14, 0, Math.PI * 2);
      ctx.fillStyle = CARD_BG;
      ctx.fill();
      ctx.strokeStyle = "#151515";
      ctx.stroke();

      // ---- Logo du restaurant DANS le dôme (sinon son nom) ---------------
      const [resto, guesto] = await Promise.all([
        loadImage(restaurantLogo),
        loadImage(GUESTO_LOGO),
      ]);
      const domeBoxW = DOME_R * 1.3;
      const domeBoxH = DOME_R - 34;
      if (resto) {
        drawContain(ctx, resto, cx - domeBoxW / 2, panelY - DOME_R + 24, domeBoxW, domeBoxH);
      } else if (title) {
        ctx.fillStyle = "#151515";
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        let fontSize = 22;
        do {
          ctx.font = `700 ${fontSize}px Georgia, "Times New Roman", serif`;
          if (ctx.measureText(title).width <= domeBoxW) break;
          fontSize -= 1;
        } while (fontSize > 11);
        ctx.fillText(title, cx, panelY - DOME_R / 2 - 8);
      }

      // ---- QR --------------------------------------------------------------
      const qrUrl = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(
        new XMLSerializer().serializeToString(svg),
      )}`;
      const qrImage = await loadImage(qrUrl);
      if (!qrImage) throw new Error("Rendu du QR impossible");
      ctx.drawImage(qrImage, PAD + QR_INSET, panelY + QR_INSET, size, size);

      // ---- « Scan to order » ---------------------------------------------
      ctx.fillStyle = "#151515";
      ctx.textAlign = "center";
      ctx.textBaseline = "middle";
      ctx.font = '700 34px Georgia, "Times New Roman", serif';
      const scanY = panelY + size + QR_INSET * 2 + SCAN_H / 2;
      ctx.fillText("Scan to order", W / 2, scanY);

      // ---- Pastille basse : logo Guesto + numéro de table ----------------
      const pillY = panelY + size + QR_INSET * 2 + SCAN_H;
      ctx.fillStyle = "#ffffff";
      roundedRect(ctx, PAD, pillY, W - PAD * 2, PILL_H, 22);
      if (guesto) {
        // Le fichier du logo a de LARGES marges : dessiné tel quel il sort
        // minuscule. On recadre la zone du mot-marque (~74 % × 36 % au centre)
        // pour qu'il occupe vraiment la pastille.
        const sx = guesto.width * 0.13;
        const sy = guesto.height * 0.28;
        const sw = guesto.width * 0.74;
        const sh = guesto.height * 0.36;
        const boxW = 150;
        const boxH = PILL_H - 18;
        const ratio = Math.min(boxW / sw, boxH / sh);
        const dw = sw * ratio;
        const dh = sh * ratio;
        ctx.drawImage(guesto, sx, sy, sw, sh, PAD + 18, pillY + (PILL_H - dh) / 2, dw, dh);
      }
      if (tableTag) {
        ctx.fillStyle = "#111111";
        ctx.font = "700 26px Arial, sans-serif";
        ctx.textAlign = "right";
        ctx.textBaseline = "middle";
        ctx.fillText(tableTag, W - PAD - 18, pillY + PILL_H / 2 + 1, W - PAD * 2 - 140);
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
          dôme blanc (logo restaurant) fusionné avec le panneau du QR. */}
      <div style={{ width: "100%", background: CARD_BG, borderRadius: 22, padding: "14px 16px", display: "flex", flexDirection: "column", alignItems: "center", gap: 0 }}>
        <div style={{ width: 150, height: 75, borderRadius: "150px 150px 0 0", background: "#fff", display: "flex", alignItems: "flex-end", justifyContent: "center", overflow: "hidden", padding: "12px 14px 4px", marginBottom: -1 }}>
          {restaurantLogo ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img src={restaurantLogo} alt={title ?? "Restaurant"} style={{ maxHeight: 46, maxWidth: "100%", objectFit: "contain" }} />
          ) : (
            <span style={{ font: '700 13px Georgia, "Times New Roman", serif', color: "#151515", textAlign: "center" }}>{title}</span>
          )}
        </div>

        <div ref={wrapRef} style={{ lineHeight: 0, background: "#fff", borderRadius: 16, padding: 12, marginBottom: 12 }}>
          <QRCodeSVG value={value} size={size} marginSize={1} bgColor="#FFFFFF" fgColor="#111111" level="M" />
        </div>

        <span style={{ font: '700 20px Georgia, "Times New Roman", serif', color: "#151515", marginBottom: 12 }}>Scan to order</span>

        <div style={{ width: "100%", background: "#fff", borderRadius: 14, padding: "8px 14px", display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10 }}>
          {/* Recadrage du mot-marque (le fichier a de larges marges). */}
          <span style={{ display: "block", width: 92, height: 30, overflow: "hidden", position: "relative", flex: "none" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={GUESTO_LOGO} alt="Guesto" style={{ position: "absolute", width: 124, height: 124, left: -16, top: -41, objectFit: "contain" }} />
          </span>
          {tableTag && <span style={{ font: "700 16px var(--font)", color: "#111" }}>{tableTag}</span>}
        </div>
      </div>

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
