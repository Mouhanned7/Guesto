"use strict";

const { app } = require("electron");
const fs = require("fs");
const path = require("path");

/**
 * Réglages persistants de la caisse — un simple fichier JSON.
 *
 * Pas de dépendance : `electron-store` est passé en ESM et ne s'importe plus
 * depuis un processus principal en CommonJS. Ce dont on a besoin tient en
 * trente lignes, et on garde la main sur le format du fichier — ce qui compte
 * le jour où il faut dépanner un poste par téléphone avec un restaurateur.
 *
 * Emplacement : %APPDATA%/Guesto Caisse/reglages.json
 */

const DEFAUTS = {
  /**
   * Adresse du back-office affiché par la caisse.
   *
   * C'est le site DÉPLOYÉ, pas une copie embarquée : chaque `vercel --prod`
   * met la caisse à jour instantanément, sans réinstaller l'application. Seule
   * la coque (fenêtre, impression, mises à jour) est versionnée.
   */
  urlBackOffice: "https://www.guesto-service.com/admin",

  /**
   * Association station → imprimante Windows : { "<id station>": "<nom Windows>" }.
   *
   * Elle vit ICI, sur le poste, et non en base : c'est le PC qui connaît ses
   * imprimantes. Le même restaurant peut avoir deux caisses branchées
   * différemment, et le nom Windows d'une imprimante change avec le pilote.
   */
  imprimantes: {},

  /**
   * Station dont l'imprimante pilote le TIROIR-CAISSE.
   *
   * Le tiroir est un électro-aimant branché sur UNE imprimante — celle de la
   * caisse, jamais celle de la cuisine. Vide = aucun tiroir sur ce poste.
   */
  stationTiroir: "",

  /** Ouvrir en plein écran au démarrage — un poste de caisse ne se redimensionne pas. */
  pleinEcran: false,

  /** Nombre de copies par ticket (certaines cuisines en veulent deux). */
  copies: 1,
};

let fichier = null;
let cache = null;

function chemin() {
  if (!fichier) fichier = path.join(app.getPath("userData"), "reglages.json");
  return fichier;
}

function lire() {
  if (cache) return cache;
  try {
    cache = { ...DEFAUTS, ...JSON.parse(fs.readFileSync(chemin(), "utf8")) };
  } catch {
    // Premier lancement, fichier effacé ou corrompu : on repart des défauts
    // plutôt que d'empêcher la caisse de s'ouvrir. Un réglage perdu se
    // resaisit ; une caisse qui refuse de démarrer arrête le service.
    cache = { ...DEFAUTS };
  }
  return cache;
}

function ecrire(partiel) {
  cache = { ...lire(), ...partiel };
  try {
    fs.mkdirSync(path.dirname(chemin()), { recursive: true });
    fs.writeFileSync(chemin(), JSON.stringify(cache, null, 2), "utf8");
  } catch (e) {
    console.error("Réglages non enregistrés :", e.message);
  }
  return cache;
}

module.exports = { lire, ecrire, chemin, DEFAUTS };
