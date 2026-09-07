import ThemeEditor from "@/components/admin/ThemeEditor";
import RestaurantGallery from "@/components/admin/RestaurantGallery";
import PublicLinks from "@/components/admin/PublicLinks";
import OrderWorkflowCard from "@/components/admin/OrderWorkflowCard";
import IdentiteFiscale from "@/components/admin/IdentiteFiscale";
import { getRestaurantTheme, getOrderWorkflow, getIdentiteFiscale } from "@/data/admin";

/** Paramètres du restaurant : thème de l'app client, photos du profil,
 *  parcours de commande et liens publics. */
export default async function ThemePage() {
  const [theme, workflow, fiscal] = await Promise.all([
    getRestaurantTheme(),
    getOrderWorkflow(),
    getIdentiteFiscale(),
  ]);
  return (
    <div>
      <ThemeEditor initial={theme} />
      {/* Galerie du profil public — hors verrou d'identité, modifiable à tout moment. */}
      <RestaurantGallery initial={theme.gallery} />
      {/* Parcours de commande : les étapes que cet établissement tient
          réellement. Réglage d'exploitation, pas d'apparence — mais c'est ici
          que l'owner vient régler « comment ça marche chez moi ». */}
      <OrderWorkflowCard initial={workflow} />
      {/* Identité fiscale : la seule section de cette page qui ait une portée
          LÉGALE. Sans matricule fiscal ni TVA, le ticket n'est pas un
          justificatif — le reste de la page ne règle que l'apparence et
          l'exploitation. */}
      <IdentiteFiscale initial={fiscal} />

      {/* Liens publics : l'owner les pose UNE fois, ensuite c'est Guesto. */}
      <PublicLinks
        initial={{
          googleMapsUrl: theme.googleMapsUrl,
          instagramUrl: theme.instagramUrl,
          facebookUrl: theme.facebookUrl,
        }}
      />
    </div>
  );
}
