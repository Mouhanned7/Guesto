import StationBoard from "@/components/admin/StationBoard";
import { getStations, getAdminMenu } from "@/data/admin";

/**
 * Postes de production — imprimantes et écrans de cuisine.
 *
 * Une commande confirmée ne concerne pas tout le monde de la même façon : le
 * bar n'a rien à faire des desserts. Chaque poste reçoit UNIQUEMENT les lignes
 * de ses catégories, sur son ticket ou sur son écran.
 *
 * C'est l'aiguillage que lisent la caisse Windows (impression) et l'App
 * Cuisine (affichage) : sans poste déclaré ici, rien ne s'imprime et aucun
 * écran n'affiche quoi que ce soit.
 */
export default async function StationsPage() {
  // Les deux ensemble : la liste des catégories n'a aucune raison d'attendre
  // celle des postes.
  const [stations, menu] = await Promise.all([getStations(), getAdminMenu()]);

  return (
    <div style={{ maxWidth: 900 }}>
      <div style={{ marginBottom: 18 }}>
        <h1 style={{ margin: 0, font: "700 22px var(--font)", color: "#1A1520" }}>
          Postes de production
        </h1>
        <p style={{ margin: "6px 0 0", font: "500 13px/1.7 var(--font)", color: "#5C5560", maxWidth: 620 }}>
          Chaque poste reçoit les commandes de <b>ses catégories</b>, et
          seulement celles-là. Une imprimante sort un ticket papier ; un écran
          de poste affiche les plats sur un téléphone posé au passe. Le
          découpage se fait à la confirmation de la commande.
        </p>
      </div>

      <StationBoard stations={stations} categories={menu.categories} />
    </div>
  );
}
