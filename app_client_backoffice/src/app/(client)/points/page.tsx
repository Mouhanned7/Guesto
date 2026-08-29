import PointsView from "@/components/loyalty/PointsView";
import { getCurrentUser, getRestaurant } from "@/data/restaurant";
import { requireOrdering } from "@/lib/features";

export default async function PointsPage() {
  // Carte seule (fast-food) : cet écran n'a pas de sens sans commande.
  await requireOrdering();

  const [user, restaurant] = await Promise.all([getCurrentUser(), getRestaurant()]);
  return <PointsView balance={user.points} isGuest={user.isGuest} logo={restaurant.logo} />;
}
