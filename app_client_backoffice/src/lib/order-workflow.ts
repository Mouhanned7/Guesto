/**
 * Parcours de commande — les RÈGLES, sans aucun accès aux données.
 *
 * Ce module vit dans `lib/` et non dans `data/` pour une raison précise : les
 * composants CLIENTS en ont besoin (le pop-up « commande confirmée » décide de
 * son bouton d'après le parcours). `data/admin.ts` importe `next/headers` —
 * l'importer depuis un composant client fait échouer le build entier.
 *
 * Ici, rien que des types et des fonctions pures : le même raisonnement, lisible
 * des deux côtés de la frontière serveur/client. `data/admin.ts` les
 * ré-exporte, les appelants serveur n'ont donc rien à changer.
 */

/** Le cycle de vie, dans l'ordre. Il ne change JAMAIS en base — les réglages
 *  ci-dessous ne décident que des étapes qu'un humain doit poser à la main. */
export const STAGE_ORDER = ["confirmed", "preparing", "served", "paid"] as const;

export interface OrderWorkflow {
  /** L'envoi du client part directement en cuisine, personne ne confirme. */
  skipConfirmation: boolean;
  /** Pas d'étape « En préparation » : la commande confirmée passe directement
   *  à l'étape suivante encore active. */
  skipPreparing: boolean;
  /** Pas d'étape « Prête » : après la préparation, on encaisse. */
  skipReady: boolean;
}

/** Parcours complet — la valeur d'un restaurant qui n'a rien réglé, et le repli
 *  quand le patch SQL n'a pas encore été joué. */
export const FULL_WORKFLOW: OrderWorkflow = {
  skipConfirmation: false,
  skipPreparing: false,
  skipReady: false,
};

/**
 * L'étape suivante que ce restaurant fait poser À LA MAIN, ou `null` s'il n'en
 * reste aucune avant l'encaissement.
 *
 * Une seule fonction pour les trois interrupteurs : ils sont indépendants, donc
 * il existe huit parcours. Répartir la règle en conditions dans chaque écran,
 * c'était huit cas à revérifier partout à chaque ajout.
 *
 * `to` est l'état FINAL à atteindre. Les étapes retirées sont franchies par
 * `advanceOrder`, qui parcourt le cycle — la base garde ses six statuts et son
 * trigger.
 */
export function nextManualStep(
  status: string,
  workflow: OrderWorkflow,
): { to: string; label: string } | null {
  const prete = workflow.skipReady ? null : { to: "served", label: "Marquer prête" };
  switch (status) {
    case "confirmed":
      return workflow.skipPreparing
        ? prete
        : { to: "preparing", label: "Mettre en préparation" };
    case "preparing":
      // Une commande DÉJÀ en préparation garde sa suite, même si l'étape vient
      // d'être retirée : elle ne doit pas se retrouver sans issue.
      return prete;
    default:
      // served → l'encaissement a son propre bouton ; paid / cancelled → fini.
      return null;
  }
}

/**
 * Reste-t-il seulement à encaisser ? Vrai dès qu'aucune étape manuelle ne
 * précède plus le paiement — quel que soit le parcours.
 */
export const readyToCash = (status: string, workflow: OrderWorkflow): boolean =>
  ["confirmed", "preparing", "served"].includes(status) &&
  nextManualStep(status, workflow) === null;
