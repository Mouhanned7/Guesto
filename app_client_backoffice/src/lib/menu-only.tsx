"use client";

import { createContext, useContext } from "react";

/**
 * Le mode de l'établissement, disponible dans toute l'App Client.
 *
 * `true` = CARTE SEULE : le convive regarde le menu, il commande au comptoir.
 * Panier, paiement, chat et suivi de commande n'existent pas pour lui.
 *
 * Pourquoi un contexte plutôt qu'une prop : le panier se retire à une douzaine
 * d'endroits (barre du bas, fiche produit, tuiles, favoris…), tous des
 * composants clients imbriqués dans des pages serveur. Faire descendre un
 * booléen jusqu'à chacun aurait modifié la signature de toute la chaîne — et
 * la première signature oubliée aurait laissé un bouton « Ajouter » dans un
 * fast-food.
 *
 * Le défaut est `false` : hors du layout client (aperçu de thème du
 * back-office, tests), l'app se comporte comme le produit complet.
 */
const MenuOnlyContext = createContext(false);

/**
 * Nombre d'articles dans la commande en cours, pour la pastille de l'onglet
 * panier. Il voyage par le même chemin que le mode : ce sont les deux seules
 * choses que la coque doit dire à des composants clients enfouis, et un second
 * provider pour un entier n'aurait rien apporté.
 */
const CartCountContext = createContext(0);

export function MenuOnlyProvider({
  value,
  cartCount = 0,
  children,
}: {
  value: boolean;
  cartCount?: number;
  children: React.ReactNode;
}) {
  return (
    <MenuOnlyContext.Provider value={value}>
      <CartCountContext.Provider value={cartCount}>{children}</CartCountContext.Provider>
    </MenuOnlyContext.Provider>
  );
}

/** `true` quand l'établissement ne prend pas les commandes depuis l'app. */
export const useMenuOnly = () => useContext(MenuOnlyContext);

/** Nombre d'articles au panier — 0 si le convive n'a rien commandé. */
export const useCartCount = () => useContext(CartCountContext);
