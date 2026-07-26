import { cookies } from "next/headers";

/**
 * Contexte « QR scanné » : quel restaurant et quelle table.
 *
 * Quand le client scanne le QR de sa table, la route /t/[token] résout le
 * jeton et pose ces deux cookies. Toutes les lectures/écritures de l'App
 * Client s'y réfèrent : deux tables scannées depuis deux téléphones donnent
 * bien deux commandes distinctes.
 *
 * Repli sur les variables d'environnement (NEXT_PUBLIC_RESTAURANT_SLUG /
 * NEXT_PUBLIC_TABLE_LABEL) quand aucun QR n'a été scanné — pratique en
 * développement pour ouvrir l'app directement.
 */

export const SCAN_RESTAURANT_COOKIE = "guesto_restaurant";
export const SCAN_TABLE_COOKIE = "guesto_table";

/** Durée de vie du contexte de table : un service (repas) confortable. */
export const SCAN_COOKIE_MAX_AGE = 60 * 60 * 8; // 8 h

const ENV_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";
const ENV_TABLE = process.env.NEXT_PUBLIC_TABLE_LABEL ?? "T2";

/** Slug du restaurant du QR scanné (ou repli env). */
export async function scannedRestaurantSlug(): Promise<string> {
  const store = await cookies();
  return store.get(SCAN_RESTAURANT_COOKIE)?.value || ENV_SLUG;
}

/** Libellé BRUT de la table du QR scanné, ex. « T2 » (ou repli env). */
export async function scannedTableLabel(): Promise<string> {
  const store = await cookies();
  return store.get(SCAN_TABLE_COOKIE)?.value || ENV_TABLE;
}

/** Libellé AFFICHÉ de la table, ex. « 2 » — le « T » technique est retiré. */
export async function scannedTableNumber(): Promise<string> {
  return (await scannedTableLabel()).replace(/^T/i, "");
}
