"use client";

import { createContext, useContext } from "react";

/**
 * Actions de fin de partie, fournies par le tableau de bord des jeux.
 *
 * Passer par un contexte évite de modifier les 14 composants de jeu : chacun
 * affiche déjà `<GameOutcome>`, qui récupère ici de quoi proposer « Rejouer »
 * et « Retour aux jeux ».
 *
 * `replay` ne demande rien au jeu : le tableau de bord change la `key` du
 * composant actif, ce qui le remonte à neuf. Aucune logique de remise à zéro
 * à écrire (ni à maintenir) dans chaque jeu.
 */
export type GameSession = {
  replay: () => void;
  exit: () => void;
};

const GameSessionContext = createContext<GameSession | null>(null);

export const GameSessionProvider = GameSessionContext.Provider;

/** `null` si le jeu est rendu hors du tableau de bord (aucune action offerte). */
export const useGameSession = () => useContext(GameSessionContext);
