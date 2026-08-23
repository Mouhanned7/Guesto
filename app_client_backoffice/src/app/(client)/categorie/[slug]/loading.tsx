import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";

/**
 * Squelette de la page catégorie — affiché À L'INSTANT du tap sur une tuile,
 * pendant que le serveur prépare les données.
 *
 * Il reproduit la vraie structure de l'écran (en-tête, compteur, grille
 * `.dish-grid` — donc responsive comme la vraie) : quand les données arrivent,
 * seules les valeurs changent, pas la mise en page. Sur une connexion lente,
 * c'est ce qui fait la différence entre « ça a réagi » et « c'est planté ».
 */
export default function CategoryLoading() {
  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)",
        display: "flex",
        flexDirection: "column",
      }}
    >
      <StatusBar time="10:40" />

      {/* en-tête : retour + titre + recherche */}
      <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "14px 24px 0" }}>
        <div className="skel" style={{ width: 44, height: 44, borderRadius: 13, flex: "none" }} />
        <div className="skel" style={{ flex: 1, height: 22, maxWidth: 160, margin: "0 auto" }} />
        <div className="skel" style={{ width: 44, height: 44, borderRadius: 13, flex: "none" }} />
      </div>

      {/* compteur + tri */}
      <div style={{ display: "flex", justifyContent: "space-between", padding: "18px 24px 0" }}>
        <div className="skel" style={{ width: 70, height: 18 }} />
        <div className="skel" style={{ width: 90, height: 18 }} />
      </div>

      {/* grille de plats — même classe que la vraie, donc mêmes colonnes */}
      <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "16px 24px 100px" }}>
        <div className="dish-grid">
          {Array.from({ length: 6 }, (_, i) => (
            <div key={i} className="skel" style={{ height: "var(--dish-h, 158px)", borderRadius: 20 }} />
          ))}
        </div>
      </div>

      <BottomNav />
    </div>
  );
}
