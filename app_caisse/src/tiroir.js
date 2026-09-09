"use strict";

const { app } = require("electron");
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFile } = require("child_process");

/**
 * Ouverture du TIROIR-CAISSE.
 *
 * ── Ce qu'est réellement un tiroir-caisse ──────────────────────────────────
 * Pas un périphérique : un électro-aimant branché sur l'imprimante à tickets
 * par un câble RJ11 (port « DK »). Il s'ouvre quand l'imprimante reçoit la
 * commande ESC/POS d'impulsion. Il n'a ni pilote, ni adresse, ni état lisible :
 * on ne peut ni savoir s'il est ouvert, ni le refermer — c'est le caissier qui
 * le repousse.
 *
 *     ESC p m t1 t2  →  1B 70 00 19 FA
 *     (broche 2, 25 ms d'impulsion, 250 ms de repos)
 *
 * ── Pourquoi un second chemin, à côté de l'impression ──────────────────────
 * Les tickets sont des pages HTML envoyées au PILOTE Windows — c'est ce qui
 * évite d'imposer WinUSB et Zadig sur chaque poste. Mais une page rendue ne
 * peut pas transporter d'octets ESC/POS. L'impulsion passe donc par un travail
 * d'impression de type RAW : Windows relaie les octets tels quels.
 *
 * ── Deux chemins, du plus simple au plus lourd ─────────────────────────────
 *   1. Écriture sur le PARTAGE de l'imprimante (`\\localhost\NOM`) — aucune
 *      dépendance native, donc rien à recompiler à chaque version d'Electron.
 *   2. `print /D:` en repli.
 *
 * Si aucun ne fonctionne chez un client, il reste une solution purement
 * administrative : créer une seconde imprimante Windows pointant sur le même
 * appareil, avec l'option « ouvrir le tiroir » du pilote activée, et imprimer
 * les reçus dessus. Moins élégant, mais infaillible.
 */

/** ESC p 0 25 250 — l'impulsion standard, acceptée par toutes les ESC/POS. */
const IMPULSION = Buffer.from([0x1b, 0x70, 0x00, 0x19, 0xfa]);

/**
 * Journal des ouvertures.
 *
 * Un tiroir qui s'ouvre à la demande est aussi un moyen de se servir. Sans
 * trace, la fonctionnalité est un risque pour le restaurateur ; avec elle,
 * c'est un outil — il sait qui a ouvert sa caisse et à quelle heure.
 *
 * CSV et non PDF : ~90 octets par ligne, ouvrable dans Excel, rotation
 * mensuelle. Point-virgule (Excel français) et BOM UTF-8 (sans quoi « espèces »
 * s'affiche « espÃ¨ces »).
 */
function journaliser(raison, resultat) {
  try {
    const dossier = path.join(app.getPath("userData"), "journal");
    fs.mkdirSync(dossier, { recursive: true });

    const maintenant = new Date();
    const mois = `${maintenant.getFullYear()}-${String(maintenant.getMonth() + 1).padStart(2, "0")}`;
    const fichier = path.join(dossier, `tiroir-${mois}.csv`);

    if (!fs.existsSync(fichier)) {
      fs.writeFileSync(fichier, "\uFEFFhorodatage;poste;raison;resultat\n", "utf8");
    }
    const ligne = [
      maintenant.toISOString(),
      os.hostname(),
      String(raison || "").replace(/[;\r\n]/g, " ").slice(0, 120),
      resultat,
    ].join(";");
    fs.appendFileSync(fichier, ligne + "\n", "utf8");
  } catch (e) {
    // Le journal ne doit JAMAIS empêcher le tiroir de s'ouvrir : un caissier
    // devant un tiroir fermé est un problème immédiat, un journal manquant ne
    // l'est pas.
    console.error("Journal du tiroir non écrit :", e.message);
  }
}

/** Écrit les octets dans le partage Windows de l'imprimante. */
function viaPartage(nomPartage) {
  return new Promise((resolve, reject) => {
    const cible = `\\\\localhost\\${nomPartage}`;
    fs.writeFile(cible, IMPULSION, (err) => (err ? reject(err) : resolve()));
  });
}

/** Repli : fichier temporaire + `print /D:`. */
function viaPrint(nomImprimante) {
  return new Promise((resolve, reject) => {
    const tmp = path.join(app.getPath("temp"), `guesto-tiroir-${Date.now()}.bin`);
    try {
      fs.writeFileSync(tmp, IMPULSION);
    } catch (e) {
      return reject(e);
    }
    execFile(
      "cmd",
      ["/c", "print", `/D:\\\\localhost\\${nomImprimante}`, tmp],
      (err) => {
        fs.unlink(tmp, () => {});
        err ? reject(err) : resolve();
      },
    );
  });
}

/**
 * Ouvre le tiroir branché sur [imprimante].
 *
 * @param {string} imprimante nom Windows (et nom de partage) de l'imprimante
 * @param {string} raison     ce qui a déclenché l'ouverture — journalisé
 */
async function ouvrir(imprimante, raison) {
  if (!imprimante) {
    journaliser(raison, "echec:aucune imprimante");
    return { erreur: "Aucune imprimante n'est désignée pour le tiroir-caisse." };
  }

  try {
    await viaPartage(imprimante);
    journaliser(raison, "ouvert");
    return { ok: true, voie: "partage" };
  } catch (e1) {
    try {
      await viaPrint(imprimante);
      journaliser(raison, "ouvert (print)");
      return { ok: true, voie: "print" };
    } catch (e2) {
      journaliser(raison, `echec:${e2.message}`);
      return {
        erreur:
          `Tiroir injoignable. Partagez l'imprimante « ${imprimante} » sous ce nom exact ` +
          `(Propriétés → Partage), ou activez l'ouverture du tiroir dans son pilote. ` +
          `(${e1.message})`,
      };
    }
  }
}

module.exports = { ouvrir, journaliser };
