/**
 * Géométrie des boutons flottants de l'App Client (panier, messages).
 *
 * Elle vit ici, et non dans chaque composant, parce que les deux boutons
 * forment une PILE : leur écart se calcule à partir de la taille et de la
 * position du bouton du bas. Tant que les valeurs étaient recopiées dans trois
 * fichiers, déplacer le panier laissait le bouton messages à l'ancienne
 * hauteur — et l'écart entre les deux dérivait sans que personne s'en aperçoive.
 */

/** Diamètre d'un bouton flottant. */
export const FAB_TAILLE = 58;

/** Hauteur du bouton du bas (le panier) au-dessus du bord de l'écran. */
export const FAB_BAS = 76;

/** Espace entre deux boutons empilés — juste de quoi les distinguer. */
export const FAB_ECART = 4;

/** Hauteur du second bouton de la pile (les messages), posé sur le premier. */
export const FAB_BAS_MESSAGES = FAB_BAS + FAB_TAILLE + FAB_ECART;
