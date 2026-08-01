import ThemeEditor from "@/components/admin/ThemeEditor";
import RestaurantGallery from "@/components/admin/RestaurantGallery";
import { getRestaurantTheme } from "@/data/admin";

/** Personnalisation du thème — chargée depuis restaurants.theme, éditée en direct. */
export default async function ThemePage() {
  const theme = await getRestaurantTheme();
  return (
    <div>
      <ThemeEditor initial={theme} />
      {/* Galerie du profil public — hors verrou d'identité, modifiable à tout moment. */}
      <RestaurantGallery initial={theme.gallery} />
    </div>
  );
}
