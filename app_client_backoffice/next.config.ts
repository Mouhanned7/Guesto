import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Accès au serveur de dev depuis le réseau local (téléphone / autre poste).
  // Nécessaire pour tester la PWA client et les back-offices via l'IP LAN.
  //
  // Next 16 bloque par défaut l'accès cross-origin aux ressources de dev
  // (/_next, HMR, chunks client). Si l'origine LAN n'est pas autorisée, le HTML
  // s'affiche mais le JS client est bloqué → l'hydratation ne se fait jamais et
  // TOUS les boutons de la page sont inertes (en prod, pas de HMR → tout marche).
  //
  // L'IP DHCP de la machine change (192.168.209.x un jour, .212.x le lendemain) :
  // on autorise les plages privées entières en wildcard (un `*` = un octet) pour
  // ne pas avoir à rééditer cette liste à chaque bail DHCP.
  allowedDevOrigins: [
    "localhost",
    "127.0.0.1",
    "192.168.*.*",
    "10.*.*.*",
    "172.*.*.*",
  ],
  // Le package-lock.json parasite à la racine du dépôt fausse la détection
  // automatique du root Turbopack.
  turbopack: {
    root: __dirname,
  },
  /**
   * La racine du domaine sert le SITE VITRINE (public/site/index.html), pas
   * l'App Client — celle-ci vit sur /bienvenue, /menu, /panier…
   *
   * Une réécriture et non une redirection : l'adresse affichée reste
   * `guesto-service.com`, sans `/site/` visible.
   *
   * `beforeFiles` : la règle doit passer AVANT la résolution des routes de
   * l'App Router. Le fichier `src/app/page.tsx` a été supprimé, mais toute
   * page ajoutée plus tard à la racine masquerait sinon le site vitrine.
   */
  async rewrites() {
    return {
      beforeFiles: [{ source: "/", destination: "/site/index.html" }],
      afterFiles: [],
      fallback: [],
    };
  },
  experimental: {
    serverActions: {
      // Téléversements de médias (photos ET vidéos de produits, logo, cover,
      // photo de profil) : tout passe par des Server Actions, dont le corps de
      // requête est plafonné à 1 Mo par défaut → « Body exceeded 1 MB limit ».
      //
      // Une vidéo de plat pèse facilement plusieurs centaines de Mo : on lève
      // le plafond très haut pour ne bloquer aucun envoi. Les images sont par
      // ailleurs réduites côté navigateur avant l'envoi (cf. lib/image-utils),
      // donc ce plafond ne sert que de filet pour les gros fichiers.
      bodySizeLimit: "1gb",
    },
  },
};

export default nextConfig;
