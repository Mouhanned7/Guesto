import PointsView from "@/components/loyalty/PointsView";
import { getCurrentUser } from "@/data/restaurant";

export default async function PointsPage() {
  const user = await getCurrentUser();
  return <PointsView balance={user.points} isGuest={user.isGuest} />;
}
