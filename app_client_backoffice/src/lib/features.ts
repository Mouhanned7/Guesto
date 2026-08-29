import { redirect } from "next/navigation";
import { getRestaurant } from "@/data/restaurant";

/**
 * Ferme un écran de COMMANDE quand l'établissement est en « carte seule ».
 *
 * À appeler en TÊTE des pages qui n'ont pas de sens sans commande : panier,
 * paiement, notation, points, historique, messages, fiche serveur.
 *
 * Le garde est dans CHAQUE PAGE et non dans `src/proxy.ts` : le proxy s'exécute
 * à chaque requête — image comprise — et ne connaît que le slug en cookie. Il
 * lui faudrait un aller-retour Supabase par navigation pour savoir le mode,
 * alors que ces pages lisent déjà le restaurant (et que `getRestaurant()` est
 * mémoïsé par rendu : le garde ne coûte donc rien à la page qui s'ouvre).
 *
 * `redirect()` lève un signal `NEXT_REDIRECT` : ne jamais l'enfermer dans un
 * `try/catch` (piège connu du dépôt, cf. CLAUDE.md).
 */
export async function requireOrdering(): Promise<void> {
  const restaurant = await getRestaurant().catch(() => null);
  if (restaurant?.menuOnly) redirect("/menu");
}
