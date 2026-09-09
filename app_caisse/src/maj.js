"use strict";

const { dialog, app } = require("electron");

/**
 * ⚠️ CHARGEMENT TARDIF, et ce n'est pas un détail de style.
 *
 * `require("electron-updater")` CONSTRUIT son `autoUpdater` à l'import, et ce
 * constructeur lit `app.getVersion()`. Importé en tête de fichier — donc au
 * chargement de `main.js`, avant qu'Electron n'ait initialisé `app` — il lève
 * « Cannot read properties of undefined (reading 'getVersion') » et
 * l'application ne s'ouvre pas du tout.
 *
 * On ne le charge donc qu'au premier usage, après `app.whenReady()`.
 */
let _updater = null;
function updater() {
  if (!_updater) _updater = require("electron-updater").autoUpdater;
  return _updater;
}

/**
 * Mise à jour de la caisse, hors Microsoft Store.
 *
 * `electron-updater` lit un `latest.yml` publié à côté de l'installeur (le
 * dossier `public/app/caisse/` du site), compare avec la version installée,
 * télécharge en arrière-plan et installe **à la fermeture de l'application**.
 *
 * ── Une différence importante avec l'App Serveur Android ───────────────────
 * Ici la mise à jour est VRAIMENT automatique : Windows n'impose pas d'écran
 * de confirmation à chaque installation, contrairement à Android. Le
 * restaurateur ne voit qu'un message discret, et la nouvelle version est en
 * place au prochain démarrage de la caisse.
 *
 * ── Ce qu'on ne fait PAS ───────────────────────────────────────────────────
 * Pas de redémarrage forcé en plein service. Une caisse qui se relance pendant
 * le coup de feu est pire que le bug qu'on voulait corriger : on installe à la
 * fermeture, et c'est tout.
 */

let fenetrePrincipale = null;
let manuel = false;

function brancherMisesAJour(fenetre) {
  fenetrePrincipale = fenetre;

  // En développement, il n'y a pas d'installeur à comparer : la vérification
  // échouerait à chaque lancement avec une erreur inutile.
  if (!app.isPackaged) {
    console.log("Mises à jour ignorées : application non empaquetée.");
    return;
  }

  const maj = updater();
  maj.autoDownload = true;
  maj.autoInstallOnAppQuit = true;

  maj.on("error", (e) => {
    console.error("Mise à jour :", e?.message || e);
    if (manuel) {
      manuel = false;
      dialog.showMessageBox(fenetrePrincipale, {
        type: "warning",
        title: "Guesto Caisse",
        message: "Impossible de vérifier les mises à jour.",
        detail: String(e?.message || e),
      });
    }
  });

  maj.on("update-not-available", () => {
    if (manuel) {
      manuel = false;
      dialog.showMessageBox(fenetrePrincipale, {
        type: "info",
        title: "Guesto Caisse",
        message: "La caisse est à jour.",
        detail: `Version ${app.getVersion()}.`,
      });
    }
  });

  maj.on("update-downloaded", async (info) => {
    manuel = false;
    const { response } = await dialog.showMessageBox(fenetrePrincipale, {
      type: "info",
      title: "Guesto Caisse",
      message: `Version ${info.version} prête à installer.`,
      detail:
        "Elle s'installera à la fermeture de la caisse.\n\n" +
        "Vous pouvez redémarrer maintenant si le service le permet — " +
        "l'application se relancera toute seule.",
      buttons: ["Plus tard", "Redémarrer maintenant"],
      defaultId: 0,
      cancelId: 0,
    });
    if (response === 1) maj.quitAndInstall();
  });

  // Au démarrage, puis toutes les six heures : un service dure rarement plus,
  // et personne ne redémarre la caisse tous les jours.
  maj.checkForUpdates().catch(() => {});
  setInterval(() => maj.checkForUpdates().catch(() => {}), 6 * 60 * 60 * 1000);
}

/** Vérification déclenchée depuis le menu — celle-là parle, même si tout va bien. */
function verifierMaintenant(fenetre, estManuel) {
  fenetrePrincipale = fenetre || fenetrePrincipale;
  if (!app.isPackaged) {
    dialog.showMessageBox(fenetrePrincipale, {
      type: "info",
      title: "Guesto Caisse",
      message: "Mises à jour indisponibles en développement.",
      detail: "Cette vérification ne fonctionne que sur une caisse installée.",
    });
    return;
  }
  manuel = !!estManuel;
  updater().checkForUpdates().catch(() => {});
}

module.exports = { brancherMisesAJour, verifierMaintenant };
