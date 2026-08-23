/**
 * Local image references. Photos were downloaded from the design's Unsplash
 * sources into /public/images (see scripts) then converted to WebP.
 * Semantic names map to dishes.
 */
export const IMG = {
  hero: "/images/1517248135467-4c7edcad34c4.webp",
  biryani: "/images/1563379091339-03b21ab4a4f8.webp",
  vegBiryani: "/images/1596797038530-2c107229654b.webp",
  shrimpNoodles: "/images/1569718212165-3a8278d5f624.webp",
  chocoLava: "/images/1551024601-bec78aea704b.webp",
  noodles: "/images/1585032226651-759b368d7246.webp",
  pizza: "/images/1565299624946-b28f40a0ae38.webp",
  burger: "/images/1568901346375-23c9450c58cd.webp",
  sushi: "/images/1579584425555-c3ce17fd4351.webp",
  tacos: "/images/1512621776951-a57141f2eefd.webp",
  coffee: "/images/1509042239860-f550ce710b93.webp",
  curry: "/images/1631452180519-c014fe946bc7.webp",
  grill: "/images/1432139555190-58524dae6a55.webp",
  food1: "/images/1633945274405-b6c8069047b0.webp",
  food2: "/images/1599043513900-ed6fe01d3833.webp",
  food3: "/images/1631515243349-e0cb75fb8d3a.webp",
  avatarWoman: "/images/1494790108377-be9c29b29330.webp",
  avatarMan: "/images/1507003211169-0a1dd7228f2d.webp",
  avatarAlt: "/images/1438761681033-6461ffad8d80.webp",
} as const;

export const ASSET = {
  // Logo Guesto officiel — réservé au branding Guesto (étiquettes QR,
  // back-office). L'app CLIENT ne l'affiche jamais en repli : un restaurant
  // sans logo montre son initiale (cf. letterBadge ci-dessous).
  logo: "/brand/guesto-logo.png",
  arrowBtn: "/assets/arrow-btn.webp",
  arrowCircle: "/assets/arrow-circle.webp",
  arrowOrange: "/assets/arrow-orange.webp",
  chevronOrange: "/assets/chevron-orange.webp",
} as const;

/**
 * Pastille SVG (data URI) portant l'initiale d'un nom — repli d'image de
 * l'app client (restaurant sans logo, catégorie sans photo). Remplace tout
 * repli sur le logo Guesto : le client ne doit voir que la marque du
 * restaurant. `color` : couleur d'accent du restaurant si disponible.
 */
export function letterBadge(name: string, color = "#F4682E"): string {
  const raw = (name ?? "").trim().charAt(0).toUpperCase() || "•";
  const letter = raw === "&" ? "&amp;" : raw === "<" ? "&lt;" : raw === ">" ? "&gt;" : raw;
  const safeColor = /^#[0-9a-fA-F]{6}$/.test(color) ? color : "#F4682E";
  const svg =
    `<svg xmlns='http://www.w3.org/2000/svg' width='192' height='192'>` +
    `<rect width='192' height='192' fill='#15100C'/>` +
    `<text x='96' y='128' font-family='Poppins, Arial, sans-serif' font-size='92' font-weight='800' fill='${safeColor}' text-anchor='middle'>${letter}</text>` +
    `</svg>`;
  return `data:image/svg+xml;utf8,${encodeURIComponent(svg)}`;
}

/**
 * Force le format WebP sur les URLs d'images stockées en base.
 * - Unsplash (imgix) : ajoute `fm=webp` + qualité raisonnable.
 * - Chemins locaux `.jpg`/`.png` hérités : bascule vers le fichier `.webp`.
 * Les autres URLs (Storage Supabase, avatars Google…) passent inchangées.
 */
export function toWebp(url: string): string {
  if (url.startsWith("https://images.unsplash.com/")) {
    const u = new URL(url);
    u.searchParams.set("fm", "webp");
    if (!u.searchParams.has("q")) u.searchParams.set("q", "75");
    return u.toString();
  }
  if (/^\/(images|assets)\/.+\.(jpg|jpeg|png)$/.test(url)) {
    return url.replace(/\.(jpg|jpeg|png)$/, ".webp");
  }
  return url;
}

/**
 * Réduit une image de banque (Unsplash / Pexels) à sa taille d'AFFICHAGE.
 *
 * Les photos du menu sont stockées en 1080×1440 (plein écran de la fiche
 * produit). Les servir telles quelles dans une carte de 200 px, c'est
 * télécharger 5 à 10 fois trop d'octets — sur la 4G d'une salle, c'est toute
 * la différence entre une grille qui apparaît et une grille qui se remplit.
 *
 * Les URLs hors banques d'images (Storage Supabase, /images locales) passent
 * inchangées : on ne sait pas les redimensionner sans casser le lien.
 */
export function thumb(url: string, w: number, h: number): string {
  try {
    if (url.startsWith("https://images.unsplash.com/")) {
      const u = new URL(url);
      u.searchParams.set("w", String(w));
      u.searchParams.set("h", String(h));
      u.searchParams.set("fit", "crop");
      u.searchParams.set("auto", "format");
      if (!u.searchParams.has("q")) u.searchParams.set("q", "75");
      return u.toString();
    }
    if (url.startsWith("https://images.pexels.com/")) {
      const u = new URL(url);
      u.searchParams.set("w", String(w));
      u.searchParams.set("h", String(h));
      u.searchParams.set("fit", "crop");
      u.searchParams.set("auto", "compress");
      u.searchParams.set("cs", "tinysrgb");
      return u.toString();
    }
  } catch {
    /* URL invalide → renvoyée telle quelle */
  }
  return url;
}
