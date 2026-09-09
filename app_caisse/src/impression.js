"use strict";

const { BrowserWindow, app } = require("electron");
const fs = require("fs");
const path = require("path");

/**
 * Service d'impression de la caisse — SILENCIEUX, avec file d'attente.
 *
 * Le ticket est une page HTML servie par le back-office
 * (`/admin/ticket/<commande>?station=<id>&auto=1`), rendue dans une fenêtre
 * invisible puis envoyée à l'imprimante via son pilote Windows.
 *
 * ── Pourquoi le pilote et non de l'ESC/POS brut ────────────────────────────
 * Envoyer des octets ESC/POS directement sur l'USB oblige, sous Windows, à
 * remplacer le pilote de l'imprimante par WinUSB avec un outil comme Zadig.
 * Impensable à faire faire à un restaurateur, et à refaire à chaque nouveau
 * poste. Le pilote constructeur sait déjà découper le papier et gérer le
 * rouleau : on lui envoie une page, il fait son travail.
 *
 * ── La file d'attente n'est pas un luxe ────────────────────────────────────
 * Imprimante éteinte, papier fini, PC redémarré en plein service : sans file,
 * le ticket est perdu et la table est oubliée. Ici il est écrit sur le disque,
 * réessayé, et ne disparaît qu'une fois sorti.
 */

/** Délais de reprise, en millisecondes. Le dernier se répète indéfiniment. */
const REPRISES = [3000, 10000, 30000, 60000];

let fileChemin = null;
let file = [];
let enCours = false;
let minuteur = null;
let onEtat = () => {};

function cheminFile() {
  if (!fileChemin) fileChemin = path.join(app.getPath("userData"), "file-impression.json");
  return fileChemin;
}

function charger() {
  try {
    file = JSON.parse(fs.readFileSync(cheminFile(), "utf8"));
  } catch {
    file = [];
  }
  return file;
}

function sauver() {
  try {
    fs.writeFileSync(cheminFile(), JSON.stringify(file, null, 2), "utf8");
  } catch (e) {
    console.error("File d'impression non enregistrée :", e.message);
  }
}

/**
 * Imprime UNE page dans une fenêtre invisible.
 *
 * `silent: true` supprime la boîte de dialogue Windows — c'est tout l'intérêt
 * de la caisse par rapport au navigateur. `deviceName` vide = imprimante par
 * défaut du poste.
 */
function imprimerPage(url, imprimante, copies) {
  return new Promise((resolve, reject) => {
    const fenetre = new BrowserWindow({
      show: false,
      webPreferences: { javascript: true },
    });

    let fini = false;
    const terminer = (err) => {
      if (fini) return;
      fini = true;
      // `destroy` et non `close` : la fenêtre n'a pas d'utilisateur pour
      // répondre à un éventuel `beforeunload`.
      if (!fenetre.isDestroyed()) fenetre.destroy();
      err ? reject(err) : resolve();
    };

    // Garde-fou : une page qui ne finit jamais de charger (site injoignable,
    // session expirée qui redirige en boucle) ne doit pas bloquer la file.
    const garde = setTimeout(
      () => terminer(new Error("Délai dépassé au chargement du ticket.")),
      30000,
    );

    fenetre.webContents.on("did-fail-load", (_e, code, desc) => {
      clearTimeout(garde);
      terminer(new Error(`Ticket illisible (${code} ${desc}).`));
    });

    fenetre.webContents.once("did-finish-load", () => {
      clearTimeout(garde);
      // Un temps de pose pour laisser les polices se charger : imprimer trop
      // tôt sort un ticket à moitié peint.
      setTimeout(() => {
        fenetre.webContents.print(
          {
            silent: true,
            printBackground: true,
            deviceName: imprimante || undefined,
            copies: Math.max(1, Math.min(5, copies || 1)),
            margins: { marginType: "none" },
          },
          (ok, raison) => terminer(ok ? null : new Error(raison || "Impression refusée.")),
        );
      }, 350);
    });

    fenetre.loadURL(url).catch((e) => {
      clearTimeout(garde);
      terminer(e);
    });
  });
}

/** Traite la file, un ticket après l'autre, sans jamais en perdre. */
async function traiter() {
  if (enCours || file.length === 0) return;
  enCours = true;

  const tache = file[0];
  try {
    await imprimerPage(tache.url, tache.imprimante, tache.copies);
    file.shift();
    sauver();
    onEtat({ restants: file.length, erreur: null });
    enCours = false;
    if (file.length) traiter();
  } catch (e) {
    tache.essais = (tache.essais || 0) + 1;
    tache.derniereErreur = e.message;
    sauver();
    onEtat({ restants: file.length, erreur: e.message, essais: tache.essais });

    const attente = REPRISES[Math.min(tache.essais - 1, REPRISES.length - 1)];
    enCours = false;
    clearTimeout(minuteur);
    minuteur = setTimeout(traiter, attente);
  }
}

/**
 * Met un ticket dans la file. Il en ressortira, même si l'imprimante est
 * éteinte au moment de l'appel — c'est le seul comportement acceptable en
 * plein service.
 */
function imprimer({ url, imprimante, copies, cle }) {
  if (!url) return { erreur: "Aucune adresse de ticket." };

  // Anti-doublon : un même ticket demandé deux fois (double clic, événement
  // temps réel reçu en double) ne sort qu'une fois tant qu'il est en file.
  if (cle && file.some((t) => t.cle === cle)) {
    return { ok: true, doublon: true, restants: file.length };
  }

  file.push({
    url,
    imprimante: imprimante || "",
    copies: copies || 1,
    cle,
    essais: 0,
    ajoute: Date.now(),
  });
  sauver();
  traiter();
  return { ok: true, restants: file.length };
}

/** Vide la file — pour le bouton « abandonner les tickets en attente ». */
function vider() {
  file = [];
  sauver();
  clearTimeout(minuteur);
  onEtat({ restants: 0, erreur: null });
  return { ok: true };
}

function etat() {
  return {
    restants: file.length,
    premier: file[0]
      ? { essais: file[0].essais, erreur: file[0].derniereErreur ?? null }
      : null,
  };
}

/** À appeler une fois l'application prête : reprend ce qui n'est pas sorti. */
function demarrer(surEtat) {
  if (typeof surEtat === "function") onEtat = surEtat;
  charger();
  if (file.length) traiter();
}

module.exports = { demarrer, imprimer, vider, etat };
