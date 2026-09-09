"use strict";

const { app, BrowserWindow, ipcMain, Menu, shell, powerSaveBlocker } = require("electron");
const path = require("path");
const fs = require("fs");
const reglages = require("./reglages");
const impression = require("./impression");
const tiroir = require("./tiroir");
const { brancherMisesAJour, verifierMaintenant } = require("./maj");

/**
 * Guesto Caisse — le back-office en application Windows.
 *
 * ── Ce que la coque apporte, et que le navigateur ne peut pas ──────────────
 *   · l'impression SILENCIEUSE des tickets sur les imprimantes du poste ;
 *   · une file d'attente qui survit à une imprimante éteinte et au redémarrage ;
 *   · l'ouverture du tiroir-caisse ;
 *   · un écran de secours quand le réseau tombe ;
 *   · la mise à jour automatique de l'application elle-même.
 *
 * ── Ce qu'elle N'EMBARQUE PAS, délibérément ────────────────────────────────
 * Le back-office affiché est le site DÉPLOYÉ. Un `vercel --prod` met donc la
 * caisse à jour instantanément, sans réinstaller quoi que ce soit : seule la
 * coque est versionnée, et elle bouge rarement.
 *
 * ── L'authentification reste celle du web ──────────────────────────────────
 * L'owner se connecte dans la fenêtre, comme sur le site. Aucune session n'est
 * dupliquée, aucune clé Supabase n'est stockée sur le PC : c'est la page qui
 * décide quoi imprimer et qui appelle le pont exposé par `preload.js`.
 */

/**
 * Nom de l'application, posé AVANT tout accès à `userData`.
 *
 * Sans lui, une application non empaquetée écrit dans `%APPDATA%\Electron` —
 * dossier partagé par toutes les applications Electron de développement, et
 * différent de celui de production. Impossible de dépanner un poste par
 * téléphone si le chemin n'est pas le même partout.
 */
app.setName("Guesto Caisse");

let fenetre = null;
let blocageVeille = null;

function creerFenetre() {
  const cfg = reglages.lire();

  fenetre = new BrowserWindow({
    width: 1440,
    height: 900,
    minWidth: 1024,
    minHeight: 640,
    show: false,
    backgroundColor: "#17131C", // la couleur de la sidebar : pas de flash blanc
    title: "Guesto Caisse",
    icon: path.join(__dirname, "..", "build", "icon.png"),
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, "preload.js"),
      contextIsolation: true,
      nodeIntegration: false,
      spellcheck: false,
    },
  });

  // Affichée seulement une fois peinte : une fenêtre blanche pendant deux
  // secondes donne l'impression d'un logiciel qui rame avant même d'ouvrir.
  fenetre.once("ready-to-show", () => {
    fenetre.show();
    if (cfg.pleinEcran) fenetre.setFullScreen(true);
  });

  fenetre.loadURL(cfg.urlBackOffice);

  // RÉSEAU COUPÉ : on bascule sur l'écran de secours EMBARQUÉ, qui affiche la
  // carte enregistrée sur ce poste.
  //
  // Une boîte de dialogue « Réessayer / Quitter » laissait la caisse
  // inutilisable, avec un écran blanc derrière. Le back-office étant rendu sur
  // Vercel, sa page ne charge pas du tout sans réseau : le secours ne peut
  // venir que d'ici, du disque.
  fenetre.webContents.on("did-fail-load", (_e, code, desc, url, principal) => {
    if (!principal || code === -3) return; // -3 = navigation annulée, normal
    console.warn(`Back-office injoignable (${code} ${desc}) → écran hors connexion.`);
    fenetre.loadFile(path.join(__dirname, "hors-ligne", "index.html"));
  });

  // Tout lien externe part dans le NAVIGATEUR : une caisse ne doit jamais se
  // retrouver bloquée sur une page qui n'est pas le back-office, sans barre
  // d'adresse pour en sortir.
  fenetre.webContents.setWindowOpenHandler(({ url }) => {
    shell.openExternal(url);
    return { action: "deny" };
  });
  fenetre.webContents.on("will-navigate", (e, url) => {
    try {
      if (new URL(url).origin !== new URL(reglages.lire().urlBackOffice).origin) {
        e.preventDefault();
        shell.openExternal(url);
      }
    } catch {
      // URL illisible (fichier local du secours) : on laisse passer.
    }
  });

  fenetre.on("closed", () => {
    fenetre = null;
  });
}

/** Menu minimal : une caisse n'a pas besoin d'un menu d'éditeur de texte. */
function construireMenu() {
  Menu.setApplicationMenu(
    Menu.buildFromTemplate([
      {
        label: "Caisse",
        submenu: [
          { label: "Recharger", accelerator: "F5", click: () => fenetre?.reload() },
          {
            label: "Plein écran",
            accelerator: "F11",
            click: () => fenetre?.setFullScreen(!fenetre.isFullScreen()),
          },
          { type: "separator" },
          { label: "Vérifier les mises à jour", click: () => verifierMaintenant(fenetre, true) },
          { label: "Dossier des réglages", click: () => shell.showItemInFolder(reglages.chemin()) },
          { type: "separator" },
          { label: "Quitter", accelerator: "Alt+F4", role: "quit" },
        ],
      },
      {
        label: "Affichage",
        submenu: [
          { role: "zoomIn", label: "Agrandir" },
          { role: "zoomOut", label: "Réduire" },
          { role: "resetZoom", label: "Taille normale" },
          { type: "separator" },
          { role: "toggleDevTools", label: "Outils de développement" },
        ],
      },
    ]),
  );
}

// UNE SEULE INSTANCE. Deux caisses ouvertes sur le même PC, ce sont deux
// écouteurs de commandes — donc deux tickets pour la même table.
if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on("second-instance", () => {
    if (!fenetre) return;
    if (fenetre.isMinimized()) fenetre.restore();
    fenetre.focus();
  });

  app.whenReady().then(() => {
    construireMenu();
    creerFenetre();

    // LA PANNE À PRÉVENIR EN PRIORITÉ : le PC s'endort et le « serveur » du
    // restaurant disparaît en plein service. Tant que la caisse est ouverte,
    // Windows ne met pas la machine en veille.
    blocageVeille = powerSaveBlocker.start("prevent-app-suspension");

    // La file d'impression reprend ce qui n'était pas sorti au dernier arrêt.
    impression.demarrer((etat) => {
      fenetre?.webContents.send("caisse:impression-etat", etat);
    });

    brancherMisesAJour(fenetre);

    app.on("activate", () => {
      if (BrowserWindow.getAllWindows().length === 0) creerFenetre();
    });
  });

  app.on("will-quit", () => {
    if (blocageVeille !== null && powerSaveBlocker.isStarted(blocageVeille)) {
      powerSaveBlocker.stop(blocageVeille);
    }
  });

  app.on("window-all-closed", () => app.quit());
}

// ---------------------------------------------------------------------------
// Pont avec la page — ce que le back-office peut demander à la caisse
// ---------------------------------------------------------------------------

/** Imprimantes vues par Windows, pour la liste déroulante des réglages. */
ipcMain.handle("caisse:imprimantes", async () => {
  if (!fenetre) return [];
  const liste = await fenetre.webContents.getPrintersAsync();
  return liste.map((i) => ({
    nom: i.name,
    description: i.displayName || i.description || "",
    defaut: !!i.isDefault,
    etat: i.status,
  }));
});

ipcMain.handle("caisse:imprimer", (_e, tache) => impression.imprimer(tache || {}));
ipcMain.handle("caisse:file-etat", () => impression.etat());
ipcMain.handle("caisse:file-vider", () => impression.vider());

/**
 * Tiroir-caisse. L'imprimante visée est celle de la station désignée dans les
 * réglages du poste — le tiroir est câblé à UNE imprimante, celle de la
 * caisse, jamais celle de la cuisine.
 */
ipcMain.handle("caisse:tiroir", async (_e, options) => {
  const cfg = reglages.lire();
  const station = cfg.stationTiroir;
  const imprimante = station ? cfg.imprimantes?.[station] : "";
  return tiroir.ouvrir(imprimante, options?.raison || "manuelle");
});

ipcMain.handle("caisse:reglages-lire", () => reglages.lire());
ipcMain.handle("caisse:reglages-ecrire", (_e, partiel) => reglages.ecrire(partiel || {}));

ipcMain.handle("caisse:version", () => app.getVersion());

// ---------------------------------------------------------------------------
// Mode hors connexion — la carte gardée sur le poste
// ---------------------------------------------------------------------------

function cheminMenu() {
  return path.join(app.getPath("userData"), "menu.json");
}

/** Le back-office envoie la carte ; on l'écrit sur le disque du poste. */
ipcMain.handle("caisse:menu-enregistrer", (_e, donnees) => {
  try {
    const contenu = {
      enregistreLe: new Date().toISOString(),
      categories: Array.isArray(donnees?.categories) ? donnees.categories : [],
    };
    fs.writeFileSync(cheminMenu(), JSON.stringify(contenu), "utf8");
    const plats = contenu.categories.reduce((n, c) => n + (c.products?.length || 0), 0);
    return {
      ok: true,
      categories: contenu.categories.length,
      plats,
      enregistreLe: contenu.enregistreLe,
    };
  } catch (e) {
    return { erreur: e.message };
  }
});

/** Relit la carte — c'est ce que lit l'écran de secours. */
ipcMain.handle("caisse:menu-lire", () => {
  try {
    return JSON.parse(fs.readFileSync(cheminMenu(), "utf8"));
  } catch {
    // Aucune carte enregistrée : l'écran de secours le DIT, il n'échoue pas.
    return null;
  }
});

ipcMain.handle("caisse:menu-info", () => {
  try {
    const c = JSON.parse(fs.readFileSync(cheminMenu(), "utf8"));
    return {
      enregistreLe: c.enregistreLe ?? null,
      categories: c.categories?.length ?? 0,
      plats: (c.categories ?? []).reduce((n, x) => n + (x.products?.length || 0), 0),
    };
  } catch {
    return { enregistreLe: null, categories: 0, plats: 0 };
  }
});

/** Quitte l'écran de secours et retente le back-office. */
ipcMain.handle("caisse:revenir-en-ligne", () => {
  fenetre?.loadURL(reglages.lire().urlBackOffice);
  return { ok: true };
});
