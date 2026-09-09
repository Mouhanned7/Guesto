"use strict";

const { contextBridge, ipcRenderer } = require("electron");

/**
 * Pont entre le back-office et la caisse.
 *
 * `contextIsolation` est actif : la page n'a AUCUN accès à Node. Elle ne voit
 * que les quelques fonctions listées ici — c'est volontairement étroit. La
 * page vient du web ; même si elle est de nous, lui ouvrir le système de
 * fichiers reviendrait à faire d'une faille du back-office une faille du PC de
 * caisse.
 *
 * Côté back-office, la détection tient en une ligne :
 *
 *     if (window.guestoCaisse) { … on tourne dans la caisse Windows … }
 *
 * Le site continue de fonctionner à l'identique dans un navigateur ordinaire,
 * où cet objet n'existe simplement pas.
 */
contextBridge.exposeInMainWorld("guestoCaisse", {
  /** Toujours `true` : sert de test d'existence lisible dans le code appelant. */
  estCaisse: true,

  /** Version de la coque (« 1.1.0 »), pour l'afficher dans les réglages. */
  version: () => ipcRenderer.invoke("caisse:version"),

  // ---- Impression ---------------------------------------------------------

  /** Imprimantes installées sur ce poste, pour une liste déroulante. */
  imprimantes: () => ipcRenderer.invoke("caisse:imprimantes"),

  /**
   * Met un ticket dans la file d'impression.
   *
   * @param {{url: string, imprimante?: string, copies?: number, cle?: string}} tache
   *   `url`  adresse de la page ticket (80 mm) à imprimer ;
   *   `cle`  identifiant anti-doublon — typiquement `commande:station`. Un
   *          même ticket demandé deux fois ne sort qu'une fois.
   *
   * Retourne dès la mise en file : l'impression se fait derrière, et le ticket
   * ressortira même si l'imprimante est éteinte à cet instant.
   */
  imprimer: (tache) => ipcRenderer.invoke("caisse:imprimer", tache),

  /** État de la file : combien de tickets attendent, et pourquoi. */
  fileEtat: () => ipcRenderer.invoke("caisse:file-etat"),

  /** Abandonne les tickets en attente (bouton de dépannage). */
  fileVider: () => ipcRenderer.invoke("caisse:file-vider"),

  // ---- Tiroir-caisse ------------------------------------------------------

  /**
   * Envoie l'impulsion d'ouverture au tiroir.
   *
   * @param {{raison?: string}} options `raison` est JOURNALISÉE : un tiroir qui
   *   s'ouvre à la demande est aussi un moyen de se servir, et le restaurateur
   *   doit pouvoir savoir qui l'a ouvert et quand.
   */
  ouvrirTiroir: (options) => ipcRenderer.invoke("caisse:tiroir", options || {}),

  // ---- Réglages du poste --------------------------------------------------

  reglagesLire: () => ipcRenderer.invoke("caisse:reglages-lire"),
  reglagesEcrire: (partiel) => ipcRenderer.invoke("caisse:reglages-ecrire", partiel),

  // ---- Mode hors connexion ------------------------------------------------
  //
  // Le back-office est rendu sur Vercel : sans réseau, la page ne charge plus
  // du tout. La caisse garde donc une copie de la CARTE sur le disque du
  // poste, et bascule sur son écran de secours embarqué quand le site est
  // injoignable. En lecture seule — les commandes, elles, arrivent par
  // internet, et rien ne peut y changer quoi que ce soit.

  /** Enregistre la carte sur ce poste (appelé par le back-office, en ligne). */
  enregistrerMenu: (donnees) => ipcRenderer.invoke("caisse:menu-enregistrer", donnees),

  /** Relit la carte enregistrée — utilisé par l'écran de secours. */
  lireMenu: () => ipcRenderer.invoke("caisse:menu-lire"),

  /** Date du dernier enregistrement, et nombre de plats. */
  menuInfo: () => ipcRenderer.invoke("caisse:menu-info"),

  /** Quitte l'écran de secours et retente le back-office. */
  revenirEnLigne: () => ipcRenderer.invoke("caisse:revenir-en-ligne"),

  // ---- Événements ---------------------------------------------------------

  /**
   * S'abonne à l'état de la file (tickets restants, erreur d'impression).
   * Retourne la fonction de désabonnement — à appeler au démontage, sinon
   * chaque navigation ajouterait un écouteur de plus.
   */
  surImpression: (callback) => {
    const relais = (_e, etat) => callback(etat);
    ipcRenderer.on("caisse:impression-etat", relais);
    return () => ipcRenderer.removeListener("caisse:impression-etat", relais);
  },
});
