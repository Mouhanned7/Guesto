/**
 * Adresse encodée dans les QR codes des tables.
 *
 * ⚠️ C'EST ICI QU'ON CHANGE L'ADRESSE.
 *
 * Le QR pointe vers le SITE PUBLIC : le téléphone du client l'ouvre depuis
 * n'importe quel réseau (4G comprise), et le push web fonctionne (HTTPS).
 * `NEXT_PUBLIC_SITE_URL` (variable d'environnement, ex. sur Vercel) reste
 * prioritaire si elle est définie.
 *
 * Pour une démo 100 % locale sans Internet, remplacez par l'IP LAN de la
 * machine, ex. "http://192.168.11.79:3000" (voir `ipconfig` → Adresse IPv4).
 */
export const SITE_FALLBACK = "https://www.guesto-service.com";

/**
 * Base d'URL des QR codes.
 *
 * Priorité :
 *   1. NEXT_PUBLIC_SITE_URL — configurée sur l'hébergeur ;
 *   2. SITE_FALLBACK ci-dessus — le domaine de production.
 *
 * ⚠️ Un QR code est IMPRIMÉ et collé sur une table : l'adresse qu'il encode ne
 * se corrige pas après coup. Vérifiez cette valeur avant toute impression.
 */
export function qrBaseUrl(): string {
  const base = process.env.NEXT_PUBLIC_SITE_URL ?? SITE_FALLBACK;
  // FORCE https sur tout domaine public : un QR en http déclenche des
  // avertissements navigateur et casse le push web. Seuls localhost et les IP
  // LAN (démo hors ligne) restent en http — pas de certificat valide là-bas.
  const isLocal = /^https?:\/\/(localhost|127\.|192\.168\.|10\.|172\.)/i.test(base);
  return isLocal ? base : base.replace(/^http:\/\//i, "https://");
}

/** URL complète encodée dans le QR d'une table (jeton unique par table). */
export function tableQrUrl(qrToken: string): string {
  return `${qrBaseUrl()}/t/${qrToken}`;
}

/**
 * URL d'un QR qui ouvre DIRECTEMENT la fiche d'un produit.
 *
 * Elle passe par `/t/<jeton>` — et non par `/produit/<slug>` — pour que les
 * cookies de contexte soient posés au passage : sans eux, l'app ne saurait pas
 * de quel restaurant il s'agit et retomberait sur le repli de développement.
 *
 * Le jeton est celui de la table « En ligne » : ce QR se colle sur une vitrine,
 * un flyer ou un chevalet, pas sur une table.
 */
export function productQrUrl(remoteToken: string, productSlug: string): string {
  return `${qrBaseUrl()}/t/${remoteToken}?next=${encodeURIComponent(`/produit/${productSlug}`)}`;
}

/**
 * Label de la table « En ligne » : table virtuelle, hors plan de salle, dont
 * le lien est partagé (réseaux sociaux, Google Maps…) pour consulter le menu
 * et commander SANS être attablé. Les commandes passées via ce lien arrivent
 * directement sur cette table — même cycle de vie que les autres, rien de
 * court-circuité.
 */
export const REMOTE_TABLE_LABEL = "En ligne";
