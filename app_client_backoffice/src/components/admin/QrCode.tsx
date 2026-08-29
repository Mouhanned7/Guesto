"use client";

import { useRef, useState } from "react";
import { QRCodeSVG } from "qrcode.react";
import { colors } from "@/lib/theme";

/**
 * Étiquette QR d'une table, prête à imprimer — carte PAYSAGE :
 *
 *     ╭──────────────────────────────────────────────────╮
 *     │  ╭────────────────╮        [ logo restaurant ]   │
 *     │  │                │                              │
 *     │  │    QR CODE     │   Ici, on prend soin de vous │
 *     │  │                │                              │
 *     │  │                │   ◀ SCAN ME        T.06      │
 *     │  ╰────────────────╯   · · · · · · · · · · · · ·  │
 *     │                       [guesto]   ☏ tél · ⌾ site  │
 *     ╰──────────────────────────────────────────────────╯
 *
 * Le FOND est TOUJOURS la couleur principale du restaurant — c'est la seule
 * chose qui distingue deux restaurants. Ne change que l'ENCRE : slogan,
 * « SCAN ME », numéro de table, contacts et mot-marque Guesto —
 *   · fond CLAIR → encre noire + mot-marque noir ;
 *   · fond FONCÉ → encre blanche + mot-marque blanc.
 * Le choix suit la luminance du fond (sinon l'encre disparaît dessus), et
 * l'owner peut le forcer.
 *
 * Le jeton encodé ne transite par aucun service externe : le QR est généré
 * localement et l'export se fait dans le navigateur.
 */

// ---------------------------------------------------------------------------
// Géométrie — UNE seule définition, en unités logiques (carte 1050 × 600).
// L'aperçu à l'écran et le fichier exporté lisent les MÊMES nombres : ce qui
// est validé à l'écran est ce qui sort de l'imprimante.
// ---------------------------------------------------------------------------
// Carte à ANGLES DROITS : le coin arrondi laissait un triangle blanc autour de
// l'étiquette une fois imprimée ou exportée en JPEG (qui ne connaît pas la
// transparence). Un rectangle franc se découpe aussi plus facilement.
const CARD = { w: 1050, h: 600, r: 0 };
// AUCUNE MARGE À GAUCHE NI À DROITE : le panneau blanc part du bord et la
// colonne de droite y va. Sur une carte de 1050 px, les 32 px de chaque côté
// ne servaient qu'à rétrécir le QR et le logo — les deux choses qu'on doit
// voir depuis l'autre bout de la table.
// Le panneau blanc respire : une marge tout autour, des coins arrondis. Il se
// lit comme une vignette posée sur la couleur du restaurant — et à
// l'impression, la marge protège le QR d'une découpe un peu franche.
/** Panneau blanc qui porte le QR. */
const PANEL = { x: 32, y: 36, w: 536, h: 528, r: 42 };
/** QR CENTRÉ dans le panneau : (536 − 456) / 2 et (528 − 456) / 2. */
const QR = { x: 72, y: 72, s: 456 };
/** Colonne de droite : de 600 à 1018. */
const COL_CX = 809;
// Le logo occupe TOUTE la largeur de la colonne : c'est l'identité du
// restaurant, elle doit se lire d'un coup d'oeil sur une carte posee sur
// la table — pas se chercher.
// Le logo prend TOUTE la largeur de la colonne : c'est l'identité du
// restaurant, elle doit se lire d'un coup d'oeil sur une carte posée sur la
// table — pas se chercher.
const LOGO = { x: 600, y: 28, w: 418, h: 206 };
const TAGLINE_Y = 288;
/** Bandeau « SCAN ME » — flèche pointant vers le QR. */
const BANNER = { x: 600, y: 366, w: 196, h: 58, tip: 40 };
const TAG = { right: 1018, cy: 396 };
const DOTS = { x: 600, y: 456, w: 418 };
/** Mot-marque Guesto. */
const MARK = { x: 600, y: 496, w: 176, h: 68 };
const CONTACT = { right: 1018, y1: 512, y2: 546 };

/** Coordonnées de la plateforme, imprimées sur chaque étiquette. */
const TAGLINE = "Ici, on prend soin de vous";
const PHONE = "+216 92 021 245";
const SITE = "guesto-service.com";

const SERIF = 'Georgia, "Times New Roman", serif';
const MONO = '"Courier New", Courier, monospace';

type Skin = "clair" | "sombre";

/** Le panneau du QR reste blanc : un QR ne se scanne pas sur un aplat teinté. */
const PANEL_BG = "#FFFFFF";

/**
 * Encre de la carte. Le fond n'entre pas ici : il vaut toujours la couleur du
 * restaurant. Seul le contraste change.
 */
function skinOf(kind: Skin, bg: string) {
  return kind === "sombre"
    ? {
        ink: "#FFFFFF",
        banner: "#FFFFFF",
        // Le bandeau est le seul aplat clair de la carte : son texte reprend
        // la couleur du restaurant plutôt qu'un noir étranger à l'identité.
        bannerInk: bg,
        mark: "/brand/guesto-logo-white.png",
      }
    : {
        ink: "#141414",
        banner: "#141414",
        bannerInk: "#FFFFFF",
        // Version DÉTOURÉE (fond transparent) : le fichier d'origine est en
        // RVB sans alpha, son fond blanc formait un rectangle sur la carte.
        mark: "/brand/guesto-logo-dark.png",
      };
}

/** Unité logique → largeur de l'aperçu (conteneur en `inline-size`). */
const u = (v: number) => `${((v / CARD.w) * 100).toFixed(3)}cqw`;

/**
 * Charge une image en ignorant celles qui échouent.
 *
 * `crossOrigin = "anonymous"` est indispensable pour le logo du restaurant
 * (servi par Supabase Storage) : sans lui le canvas serait « teinté » et
 * `toBlob()` lèverait une SecurityError — tout l'export échouerait.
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

/**
 * Luminance relative d'une couleur `#rgb` / `#rrggbb` (0 = noir, 1 = blanc).
 *
 * C'est elle qui décide de l'encre : sur un fond clair il faut du noir, sur un
 * fond foncé du blanc — sinon slogan, numéro de table et mot-marque Guesto
 * s'effacent dans le fond.
 */
function luminance(hex: string): number {
  const m = /^#?([0-9a-f]{3}|[0-9a-f]{6})$/i.exec((hex ?? "").trim());
  if (!m) return 1;
  const h = m[1].length === 3 ? m[1].replace(/./g, (c) => c + c) : m[1];
  const r = parseInt(h.slice(0, 2), 16);
  const g = parseInt(h.slice(2, 4), 16);
  const b = parseInt(h.slice(4, 6), 16);
  return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
}

/** Trace un rectangle à coins arrondis (chemin seul, sans peinture). */
function roundedPath(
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

/** Réduit la taille de police jusqu'à ce que le texte tienne dans `maxW`. */
function fitFont(
  ctx: CanvasRenderingContext2D,
  text: string,
  maxW: number,
  start: number,
  family: string,
  min = 10,
) {
  let size = start;
  do {
    ctx.font = `700 ${size}px ${family}`;
    if (ctx.measureText(text).width <= maxW) break;
    size -= 1;
  } while (size > min);
  return size;
}

/** Petit téléphone au trait (contour : aucun aplat de fond à connaître). */
function drawPhoneIcon(ctx: CanvasRenderingContext2D, x: number, y: number, s: number, color: string) {
  const w = s * 0.64;
  ctx.strokeStyle = color;
  ctx.lineWidth = s * 0.1;
  roundedPath(ctx, x, y, w, s, s * 0.18);
  ctx.stroke();
  ctx.beginPath();
  ctx.moveTo(x + w * 0.33, y + s * 0.14);
  ctx.lineTo(x + w * 0.67, y + s * 0.14);
  ctx.stroke();
}

/** Petit globe au trait. */
function drawGlobeIcon(ctx: CanvasRenderingContext2D, cx: number, cy: number, r: number, color: string) {
  ctx.strokeStyle = color;
  ctx.lineWidth = r * 0.18;
  ctx.beginPath();
  ctx.arc(cx, cy, r, 0, Math.PI * 2);
  ctx.stroke();
  ctx.beginPath();
  ctx.ellipse(cx, cy, r * 0.46, r, 0, 0, Math.PI * 2);
  ctx.stroke();
  ctx.beginPath();
  ctx.moveTo(cx - r, cy);
  ctx.lineTo(cx + r, cy);
  ctx.stroke();
}

export default function QrCode({
  value,
  downloadName,
  title,
  subtitle,
  restaurantLogo,
  restaurantColor,
  variant = "editor",
}: {
  value: string;
  downloadName?: string;
  /** Nom du restaurant — affiché en tête (repli si aucun logo). */
  title?: string;
  /** Libellé de la table, ex. « Table 5 » → imprimé « T.05 ». */
  subtitle?: string;
  restaurantLogo?: string;
  /** Couleur principale du restaurant — c'est le FOND de l'étiquette. */
  restaurantColor?: string;
  /**
   * `editor` : la carte AVEC ses réglages et le bouton de téléchargement.
   * `card`   : la carte seule — c'est ce que la planche imprimable empile,
   *            page après page. L'habillage y reste celui détecté
   *            automatiquement : une planche de 40 étiquettes n'a pas à porter
   *            40 jeux de boutons que personne ne peut cliquer sur du papier.
   */
  variant?: "editor" | "card";
}) {
  const wrapRef = useRef<HTMLDivElement>(null);
  const [busy, setBusy] = useState(false);
  const bg = restaurantColor || "#F4682E";
  /** Habillage déduit du FOND ; `forced` le remplace si l'owner tranche. */
  const detected: Skin = luminance(bg) < 0.55 ? "sombre" : "clair";
  const [forced, setForced] = useState<Skin | null>(null);
  const skin = skinOf(forced ?? detected, bg);

  /** « Table 5 » → « T.05 » (format de l'étiquette). Sinon, le libellé brut. */
  const tableTag = (() => {
    const digits = (subtitle ?? "").match(/\d+/)?.[0];
    return digits ? `T.${digits.padStart(2, "0")}` : "";
  })();

  const download = async () => {
    const svg = wrapRef.current?.querySelector("svg");
    if (!svg || busy) return;
    setBusy(true);

    try {
      // Rendu à 4× : à 4200 px de large, l'étiquette reste nette bien au-delà
      // d'une carte de table imprimée.
      const SCALE = 4;
      const canvas = document.createElement("canvas");
      canvas.width = CARD.w * SCALE;
      canvas.height = CARD.h * SCALE;
      const ctx = canvas.getContext("2d");
      if (!ctx) throw new Error("Canvas indisponible");
      ctx.scale(SCALE, SCALE);

      // Fond blanc (le JPEG ignore la transparence), puis la carte colorée.
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(0, 0, CARD.w, CARD.h);
      ctx.fillStyle = bg;
      roundedPath(ctx, 0, 0, CARD.w, CARD.h, CARD.r);
      ctx.fill();

      // Tout ce qui suit est DÉCOUPÉ à la carte, comme l'aperçu HTML le fait
      // déjà (`overflow: hidden`). Sans effet tant que la carte est à angles
      // droits — mais le panneau et les contacts touchent désormais les bords :
      // le jour où un arrondi revient, l'export le respectera sans qu'on ait à
      // y repenser.
      roundedPath(ctx, 0, 0, CARD.w, CARD.h, CARD.r);
      ctx.clip();

      // ---- Panneau blanc du QR ------------------------------------------
      ctx.fillStyle = PANEL_BG;
      roundedPath(ctx, PANEL.x, PANEL.y, PANEL.w, PANEL.h, PANEL.r);
      ctx.fill();

      const [resto, mark] = await Promise.all([
        loadImage(restaurantLogo),
        loadImage(skin.mark),
      ]);

      // ---- QR --------------------------------------------------------------
      // Le SVG est CLONÉ avec des dimensions explicites à la taille finale :
      // sérialisé tel quel (dimensionné pour l'aperçu), il serait rastérisé
      // petit puis agrandi — donc flou à l'impression.
      const clone = svg.cloneNode(true) as SVGElement;
      clone.removeAttribute("style");
      clone.setAttribute("width", String(QR.s * SCALE));
      clone.setAttribute("height", String(QR.s * SCALE));
      const qrUrl = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(
        new XMLSerializer().serializeToString(clone),
      )}`;
      const qrImage = await loadImage(qrUrl);
      if (!qrImage) throw new Error("Rendu du QR impossible");
      ctx.drawImage(qrImage, QR.x, QR.y, QR.s, QR.s);

      // ---- Logo du restaurant (ou son nom) --------------------------------
      ctx.textAlign = "center";
      ctx.textBaseline = "middle";
      if (resto) {
        drawContain(ctx, resto, LOGO.x, LOGO.y, LOGO.w, LOGO.h);
      } else if (title) {
        ctx.fillStyle = skin.ink;
        fitFont(ctx, title, LOGO.w, 42, SERIF);
        ctx.fillText(title, COL_CX, LOGO.y + LOGO.h / 2);
      }

      // ---- Accroche --------------------------------------------------------
      ctx.fillStyle = skin.ink;
      fitFont(ctx, TAGLINE, DOTS.w, 31, SERIF);
      ctx.fillText(TAGLINE, COL_CX, TAGLINE_Y);

      // ---- Bandeau « SCAN ME » (flèche vers le QR) ------------------------
      ctx.fillStyle = skin.banner;
      ctx.beginPath();
      ctx.moveTo(BANNER.x, BANNER.y + BANNER.h / 2);
      ctx.lineTo(BANNER.x + BANNER.tip, BANNER.y);
      ctx.lineTo(BANNER.x + BANNER.w, BANNER.y);
      ctx.lineTo(BANNER.x + BANNER.w, BANNER.y + BANNER.h);
      ctx.lineTo(BANNER.x + BANNER.tip, BANNER.y + BANNER.h);
      ctx.closePath();
      ctx.fill();
      ctx.fillStyle = skin.bannerInk;
      // `letterSpacing` n'existe pas partout : l'absence dégrade proprement.
      const spaced = ctx as CanvasRenderingContext2D & { letterSpacing?: string };
      spaced.letterSpacing = "3px";
      ctx.font = `700 25px ${MONO}`;
      ctx.fillText(
        "SCAN ME",
        BANNER.x + BANNER.tip + (BANNER.w - BANNER.tip) / 2,
        BANNER.y + BANNER.h / 2 + 1,
      );
      spaced.letterSpacing = "0px";

      // ---- Numéro de table -------------------------------------------------
      if (tableTag) {
        ctx.fillStyle = skin.ink;
        ctx.textAlign = "right";
        fitFont(ctx, tableTag, 210, 68, SERIF, 30);
        ctx.fillText(tableTag, TAG.right, TAG.cy);
      }

      // ---- Filet pointillé -------------------------------------------------
      ctx.strokeStyle = skin.ink;
      ctx.lineWidth = 3;
      ctx.lineCap = "round";
      ctx.setLineDash([1, 11]);
      ctx.beginPath();
      ctx.moveTo(DOTS.x, DOTS.y);
      ctx.lineTo(DOTS.x + DOTS.w, DOTS.y);
      ctx.stroke();
      ctx.setLineDash([]);

      // ---- Mot-marque Guesto (PNG transparent, calé à gauche) -------------
      if (mark) {
        const ratio = Math.min(MARK.w / mark.width, MARK.h / mark.height);
        const dw = mark.width * ratio;
        const dh = mark.height * ratio;
        ctx.drawImage(mark, MARK.x, MARK.y + (MARK.h - dh) / 2, dw, dh);
      }

      // ---- Contacts (téléphone + site) ------------------------------------
      ctx.fillStyle = skin.ink;
      ctx.textAlign = "right";
      ctx.textBaseline = "middle";
      ctx.font = `700 20px Arial, Helvetica, sans-serif`;
      ctx.fillText(PHONE, CONTACT.right, CONTACT.y1);
      ctx.fillText(SITE, CONTACT.right, CONTACT.y2);
      const phoneW = ctx.measureText(PHONE).width;
      const siteW = ctx.measureText(SITE).width;
      drawPhoneIcon(ctx, CONTACT.right - phoneW - 30, CONTACT.y1 - 11, 22, skin.ink);
      drawGlobeIcon(ctx, CONTACT.right - siteW - 21, CONTACT.y2, 11, skin.ink);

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

  const chip = (active: boolean): React.CSSProperties => ({
    padding: "0 10px",
    height: 28,
    borderRadius: 9,
    border: "1px solid " + (active ? "transparent" : "#E4DFDA"),
    background: active ? "#1A1520" : "#fff",
    color: active ? "#fff" : "#5C5560",
    font: "600 11.5px var(--font)",
    cursor: "pointer",
  });

  return (
    <div style={{ display: "flex", flexDirection: "column", alignItems: "stretch", gap: 12 }}>
      {/* Aperçu — MÊME géométrie que le fichier exporté, exprimée en `cqw`
          (pourcentages de la largeur du conteneur) : la carte reste fidèle
          quelle que soit la place disponible, sans mesurer quoi que ce soit. */}
      <div
        style={{
          containerType: "inline-size",
          position: "relative",
          width: "100%",
          aspectRatio: `${CARD.w} / ${CARD.h}`,
          background: bg,
          borderRadius: u(CARD.r),
          overflow: "hidden",
          fontFamily: SERIF,
        }}
      >
        {/* Panneau + QR */}
        <div
          style={{
            position: "absolute",
            left: u(PANEL.x),
            top: u(PANEL.y),
            width: u(PANEL.w),
            height: u(PANEL.h),
            background: PANEL_BG,
            borderRadius: u(PANEL.r),
          }}
        />
        <div
          ref={wrapRef}
          style={{ position: "absolute", left: u(QR.x), top: u(QR.y), width: u(QR.s), height: u(QR.s), lineHeight: 0 }}
        >
          <QRCodeSVG
            value={value}
            size={QR.s}
            marginSize={0}
            bgColor="#FFFFFF"
            fgColor="#111111"
            level="M"
            style={{ width: "100%", height: "100%", display: "block" }}
          />
        </div>

        {/* Logo du restaurant (ou son nom) */}
        <div
          style={{
            position: "absolute",
            left: u(LOGO.x),
            top: u(LOGO.y),
            width: u(LOGO.w),
            height: u(LOGO.h),
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          {restaurantLogo ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img src={restaurantLogo} alt={title ?? "Restaurant"} style={{ maxWidth: "100%", maxHeight: "100%", objectFit: "contain" }} />
          ) : (
            <span style={{ fontSize: u(40), fontWeight: 700, color: skin.ink, textAlign: "center", lineHeight: 1.15 }}>{title}</span>
          )}
        </div>

        {/* Accroche */}
        <div
          style={{
            position: "absolute",
            left: u(DOTS.x),
            top: u(TAGLINE_Y - 22),
            width: u(DOTS.w),
            textAlign: "center",
            fontSize: u(31),
            fontWeight: 700,
            color: skin.ink,
          }}
        >
          {TAGLINE}
        </div>

        {/* Bandeau « SCAN ME » — flèche taillée au clip-path */}
        <div
          style={{
            position: "absolute",
            left: u(BANNER.x),
            top: u(BANNER.y),
            width: u(BANNER.w),
            height: u(BANNER.h),
            background: skin.banner,
            clipPath: `polygon(0% 50%, ${((BANNER.tip / BANNER.w) * 100).toFixed(2)}% 0%, 100% 0%, 100% 100%, ${((BANNER.tip / BANNER.w) * 100).toFixed(2)}% 100%)`,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            paddingLeft: u(BANNER.tip),
            boxSizing: "border-box",
          }}
        >
          <span style={{ fontFamily: MONO, fontSize: u(25), fontWeight: 700, letterSpacing: u(3), color: skin.bannerInk }}>
            SCAN ME
          </span>
        </div>

        {/* Numéro de table */}
        {tableTag && (
          <div
            style={{
              position: "absolute",
              right: u(CARD.w - TAG.right),
              top: u(TAG.cy - 40),
              height: u(80),
              display: "flex",
              alignItems: "center",
              fontSize: u(68),
              fontWeight: 700,
              color: skin.ink,
              lineHeight: 1,
              whiteSpace: "nowrap",
            }}
          >
            {tableTag}
          </div>
        )}

        {/* Filet pointillé */}
        <div
          style={{
            position: "absolute",
            left: u(DOTS.x),
            top: u(DOTS.y),
            width: u(DOTS.w),
            height: u(3),
            backgroundImage: `repeating-linear-gradient(to right, ${skin.ink} 0 ${u(3)}, transparent ${u(3)} ${u(14)})`,
          }}
        />

        {/* Mot-marque Guesto — PNG transparent : le fond de la carte
            (couleur du restaurant) passe au travers. */}
        <span
          style={{
            position: "absolute",
            left: u(MARK.x),
            top: u(MARK.y),
            width: u(MARK.w),
            height: u(MARK.h),
            display: "flex",
            alignItems: "center",
            justifyContent: "flex-start",
          }}
        >
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={skin.mark} alt="Guesto" style={{ maxWidth: "100%", maxHeight: "100%", objectFit: "contain" }} />
        </span>

        {/* Contacts */}
        <div
          style={{
            position: "absolute",
            right: u(CARD.w - CONTACT.right),
            top: u(CONTACT.y1 - 18),
            display: "flex",
            flexDirection: "column",
            alignItems: "flex-end",
            gap: u(12),
            fontFamily: "Arial, Helvetica, sans-serif",
            fontSize: u(20),
            fontWeight: 700,
            color: skin.ink,
          }}
        >
          <span style={{ display: "flex", alignItems: "center", gap: u(9) }}>
            <svg width={u(14)} height={u(22)} viewBox="0 0 14 22" fill="none" stroke={skin.ink} strokeWidth="2">
              <rect x="1" y="1" width="12" height="20" rx="3" />
              <path d="M5 4h4" />
            </svg>
            {PHONE}
          </span>
          <span style={{ display: "flex", alignItems: "center", gap: u(9) }}>
            <svg width={u(22)} height={u(22)} viewBox="0 0 22 22" fill="none" stroke={skin.ink} strokeWidth="2">
              <circle cx="11" cy="11" r="10" />
              <ellipse cx="11" cy="11" rx="4.6" ry="10" />
              <path d="M1 11h20" />
            </svg>
            {SITE}
          </span>
        </div>
      </div>

      {/* Habillage : automatique d'après le logo, forçable si la détection
          se trompe (logo à fond transparent très contrasté, par exemple). */}
      {variant === "editor" && (
      <div style={{ display: "flex", alignItems: "center", gap: 6, flexWrap: "wrap" }}>
        <span style={{ font: "500 11.5px var(--font)", color: "#9A9299", marginRight: 2 }}>Habillage</span>
        <button type="button" onClick={() => setForced(null)} style={chip(forced === null)}>
          Auto ({detected})
        </button>
        <button type="button" onClick={() => setForced("clair")} style={chip(forced === "clair")}>
          Clair
        </button>
        <button type="button" onClick={() => setForced("sombre")} style={chip(forced === "sombre")}>
          Sombre
        </button>
      </div>
      )}

      {variant === "editor" && downloadName && (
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
