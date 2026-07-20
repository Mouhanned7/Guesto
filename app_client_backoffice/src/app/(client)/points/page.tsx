import PointsView from "@/components/loyalty/PointsView";
import { getCurrentUser, getRestaurant } from "@/data/restaurant";

export default async function PointsPage() {
  const [user, restaurant] = await Promise.all([getCurrentUser(), getRestaurant()]);
  return <PointsView balance={user.points} isGuest={user.isGuest} logo={restaurant.logo} />;
}
