import PanelSkeleton from "@/components/admin/PanelSkeleton";

/** Squelette instantané du back-office Owner pendant le rendu serveur d'une
 *  page — la coque (sidebar + header) du layout reste affichée. */
export default function AdminPanelLoading() {
  return <PanelSkeleton />;
}
