import ThemeEditor from "@/components/admin/ThemeEditor";
import { getRestaurantTheme } from "@/data/admin";

/** Personnalisation du thème — chargée depuis restaurants.theme, éditée en direct. */
export default async function ThemePage() {
  const theme = await getRestaurantTheme();
  return <ThemeEditor initial={theme} />;
}
