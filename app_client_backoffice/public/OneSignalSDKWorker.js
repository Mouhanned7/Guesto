// Service worker UNIQUE de l'application.
//
// Il porte deux choses :
//   1. le push OneSignal (importScripts ci-dessous) ;
//   2. le gestionnaire `fetch` que Chrome EXIGE pour proposer l'installation
//      en PWA. Sans lui, « Installer l'application » échoue avec une erreur
//      générique — c'est ce qui se passait ici.
//
// UN SEUL worker, et non deux : deux enregistrements sur le même scope (« / »)
// se remplacent l'un l'autre. En ajouter un pour la PWA aurait désinscrit
// celui de OneSignal, et le push serait mort en silence. C'est le montage
// « service worker existant » documenté par OneSignal.
importScripts("https://cdn.onesignal.com/sdks/web/v16/OneSignalSDK.sw.js");

// Prise de contrôle immédiate : sans cela, la première visite installe le
// worker mais ne le laisse gouverner qu'au rechargement suivant — et
// l'installation reste refusée pendant toute la première session.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => event.waitUntil(self.clients.claim()));

// RÉSEAU SEUL, aucun cache.
//
// C'est délibéré. Une app de commande à table sert un menu, des prix et des
// états de commande qui changent pendant le service : un cache rendrait un
// plat retiré de la carte, un prix d'hier, ou une commande « en préparation »
// déjà encaissée. La seule chose demandée à ce gestionnaire est d'exister.
self.addEventListener("fetch", (event) => {
  event.respondWith(fetch(event.request));
});
