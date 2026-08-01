import { redirect } from "next/navigation";

/**
 * Jeux EN PRÉPARATION : la section entière est INACCESSIBLE (redirection),
 * pas seulement masquée par un message. Tout le code des jeux (GamesBoard,
 * SpinWheel, quiz…) reste dans le dépôt — au lancement, il suffira de
 * rebrancher `<GamesBoard />` ici et de réactiver GAMES_ENABLED dans
 * lib/game-actions.ts.
 */
export default function GamesPage() {
  redirect("/menu");
}
