/**
 * Adresse encodée dans les QR codes des tables.
 *
 * ⚠️ C'EST ICI QU'ON CHANGE L'ADRESSE. Le QR doit pointer vers une adresse
 * joignable depuis le TÉLÉPHONE du client — donc l'IP de la machine sur le
 * réseau local (Wi-Fi du restaurant), jamais « localhost » qui, sur un
 * téléphone, désigne le téléphone lui-même.
 *
 * Pour connaître l'IP de la machine : `ipconfig` (Windows) → « Adresse IPv4 ».
 * Elle change à chaque bail DHCP : si les QR ne s'ouvrent plus, c'est la
 * première chose à vérifier ici.
 */
export const QR_HOST = "192.168.11.79:3000";

/** Protocole utilisé avec QR_HOST (http en réseau local, https en production). */
export const QR_PROTOCOL = "http";

/**
 * Base d'URL des QR codes.
 *
 * Priorité :
 *   1. NEXT_PUBLIC_SITE_URL — le vrai domaine, en production ;
 *   2. QR_HOST ci-dessus — l'IP LAN, en développement / démo sur place.
 */
export function qrBaseUrl(): string {
  return process.env.NEXT_PUBLIC_SITE_URL ?? `${QR_PROTOCOL}://${QR_HOST}`;
}

/** URL complète encodée dans le QR d'une table (jeton unique par table). */
export function tableQrUrl(qrToken: string): string {
  return `${qrBaseUrl()}/t/${qrToken}`;
}
