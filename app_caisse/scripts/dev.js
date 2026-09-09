"use strict";

/**
 * Lance la caisse en développement, en neutralisant ELECTRON_RUN_AS_NODE.
 *
 * ── Pourquoi ce détour ─────────────────────────────────────────────────────
 * VS Code (et plusieurs outils qui embarquent Electron) exportent
 * `ELECTRON_RUN_AS_NODE=1` dans le terminal intégré. Cette variable fait
 * démarrer `electron.exe` comme un simple Node : le module `electron` intégré
 * n'est plus enregistré, `require("electron")` retombe sur le paquet npm — qui
 * n'exporte qu'un chemin de fichier — et l'application meurt sur un
 * « Cannot read properties of undefined (reading 'app') » parfaitement
 * incompréhensible.
 *
 * Une heure de recherche la première fois. On la supprime à la source.
 * (En production, l'application empaquetée n'est jamais lancée par npm : ce
 * script ne sert qu'au développement.)
 */

const { spawn } = require("child_process");
const electron = require("electron");

const env = { ...process.env };
delete env.ELECTRON_RUN_AS_NODE;

const enfant = spawn(electron, ["."], { stdio: "inherit", env });
enfant.on("close", (code) => process.exit(code ?? 0));
