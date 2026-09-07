"use client";

/**
 * Pont vers la caisse Windows (application Electron `app_caisse`).
 *
 * La coque expose `window.guestoCaisse` via son `preload.js`. Dans un
 * navigateur ordinaire, cet objet n'existe pas — et **tout le back-office doit
 * continuer de fonctionner à l'identique**. D'où la règle unique de ce
 * module : on ne suppose jamais sa présence, on la teste.
 *
 *     const caisse = laCaisse();
 *     if (!caisse) return;   // navigateur : rien à faire
 *
 * Ce fichier ne contient QUE la déclaration de types et l'accesseur. Aucune
 * logique : elle vivrait alors en double avec le processus principal.
 */

export interface Imprimante {
  nom: string;
  description: string;
  defaut: boolean;
  etat: number;
}

export interface EtatFile {
  restants: number;
  erreur?: string | null;
  essais?: number;
}

export interface ReglagesCaisse {
  urlBackOffice?: string;
  /** station → nom Windows de l'imprimante. Vit sur le POSTE, pas en base. */
  imprimantes?: Record<string, string>;
  /** Station dont l'imprimante pilote le tiroir-caisse. Vide = aucun tiroir. */
  stationTiroir?: string;
  pleinEcran?: boolean;
  copies?: number;
}

export interface Caisse {
  estCaisse: true;
  version: () => Promise<string>;

  imprimantes: () => Promise<Imprimante[]>;
  imprimer: (tache: {
    url: string;
    imprimante?: string;
    copies?: number;
    /** Anti-doublon, typiquement `commande:station`. */
    cle?: string;
  }) => Promise<{ ok?: boolean; erreur?: string; doublon?: boolean; restants?: number }>;
  fileEtat: () => Promise<{ restants: number; premier: { essais: number; erreur: string | null } | null }>;
  fileVider: () => Promise<{ ok: boolean }>;

  /** `raison` est journalisée : un tiroir qui s'ouvre doit laisser une trace. */
  ouvrirTiroir: (options?: { raison?: string }) => Promise<{ ok?: boolean; erreur?: string; voie?: string }>;

  reglagesLire: () => Promise<ReglagesCaisse>;
  reglagesEcrire: (partiel: Partial<ReglagesCaisse>) => Promise<ReglagesCaisse>;

  enregistrerMenu: (donnees: {
    categories: { name: string; products: unknown[] }[];
  }) => Promise<{ ok?: boolean; erreur?: string; categories?: number; plats?: number; enregistreLe?: string }>;
  lireMenu: () => Promise<{ enregistreLe: string; categories: unknown[] } | null>;
  menuInfo: () => Promise<{ enregistreLe: string | null; categories: number; plats: number }>;
  revenirEnLigne: () => Promise<{ ok: boolean }>;

  surImpression: (callback: (etat: EtatFile) => void) => () => void;
}

declare global {
  interface Window {
    guestoCaisse?: Caisse;
  }
}

/**
 * La caisse, ou `null` dans un navigateur.
 *
 * Toujours appelée à l'exécution, jamais au rendu serveur : `window` n'existe
 * pas côté serveur, et un composant qui l'interrogerait pendant le rendu
 * planterait le build.
 */
export function laCaisse(): Caisse | null {
  if (typeof window === "undefined") return null;
  return window.guestoCaisse ?? null;
}
