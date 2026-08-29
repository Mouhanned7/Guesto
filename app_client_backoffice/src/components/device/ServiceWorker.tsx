"use client";

import { useEffect } from "react";

/**
 * Enregistre le service worker de l'application.
 *
 * Chrome refuse d'installer une PWA sans service worker portant un
 * gestionnaire `fetch` : « Installer l'application » échouait sur une erreur
 * générique, sans rien dire de plus.
 *
 * C'est le MÊME fichier que celui du push (`/OneSignalSDKWorker.js`), et c'est
 * volontaire : deux enregistrements sur le scope « / » se remplacent l'un
 * l'autre, un worker dédié à la PWA aurait donc désinscrit celui de OneSignal
 * et tué le push en silence. Le SDK OneSignal enregistrera plus tard la même
 * URL au même scope — le navigateur lui rendra simplement cet enregistrement.
 *
 * On l'enregistre ICI plutôt que d'attendre OneSignal : le SDK ne pose son
 * worker qu'au moment où le push entre en jeu, alors que l'installation doit
 * être proposée dès la première visite — y compris là où le push n'existe pas
 * (iPhone hors app installée).
 */
export default function ServiceWorker() {
  useEffect(() => {
    if (!("serviceWorker" in navigator)) return;
    // Après le chargement : l'enregistrement d'un worker entre en concurrence
    // avec les requêtes de la page, et rien ici n'est urgent.
    const poser = () => {
      navigator.serviceWorker.register("/OneSignalSDKWorker.js", { scope: "/" }).catch(() => {
        // Origine non sécurisée, navigation privée, worker bloqué par une
        // politique d'entreprise : l'app fonctionne sans, elle n'est
        // simplement pas installable. Rien à dire au convive.
      });
    };
    if (document.readyState === "complete") poser();
    else {
      window.addEventListener("load", poser, { once: true });
      return () => window.removeEventListener("load", poser);
    }
  }, []);

  return null;
}
