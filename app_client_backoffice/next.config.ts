import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Accès au serveur de dev depuis le réseau local (téléphone / autre poste).
  // Nécessaire pour tester la PWA client et les back-offices via l'IP LAN.
  allowedDevOrigins: ["192.168.212.79", "192.168.66.79", "localhost"],
  // Le package-lock.json parasite à la racine du dépôt fausse la détection
  // automatique du root Turbopack.
  turbopack: {
    root: __dirname,
  },
};

export default nextConfig;
