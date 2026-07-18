import { redirect } from "next/navigation";

/** La section Commandes vit désormais dans /admin/tables (historique par
 *  table + détail) — redirection pour les anciens liens/favoris. */
export default function OrdersPage() {
  redirect("/admin/tables");
}
