import GamesBoard from "@/components/games/GamesBoard";
import { getGamesState } from "@/data/games";

export default async function GamesPage() {
  const { balance, playedToday } = await getGamesState();
  return <GamesBoard initialBalance={balance} initialPlayed={playedToday} />;
}
