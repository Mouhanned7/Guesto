/**
 * Squelette de la fiche produit — affiché À L'INSTANT du tap sur un plat.
 *
 * Même silhouette que la vraie fiche : héros photo (`.product-hero`,
 * responsive comme la vraie), titre, prix, lignes de description, barre
 * d'action en bas. Les données arrivent du cache du menu presque aussitôt ;
 * la photo, plus lourde, se pose en dernier sans jamais bloquer le texte.
 */
export default function ProductLoading() {
  return (
    <div style={{ position: "absolute", inset: 0, background: "#fff", overflow: "hidden" }}>
      <div style={{ position: "absolute", inset: 0, overflowY: "auto", overflowX: "hidden", paddingBottom: 112 }} className="noscroll">
        {/* héros photo */}
        <div className="product-hero skel" style={{ borderRadius: 0 }} />

        {/* titre + prix + note */}
        <div style={{ padding: "20px 24px 0" }}>
          <div className="skel" style={{ width: "70%", height: 24 }} />
          <div style={{ display: "flex", justifyContent: "space-between", marginTop: 14 }}>
            <div className="skel" style={{ width: 110, height: 20 }} />
            <div className="skel" style={{ width: 70, height: 20 }} />
          </div>
        </div>

        {/* description */}
        <div style={{ padding: "20px 24px 0", display: "flex", flexDirection: "column", gap: 9 }}>
          <div className="skel" style={{ width: "100%", height: 13 }} />
          <div className="skel" style={{ width: "92%", height: 13 }} />
          <div className="skel" style={{ width: "60%", height: 13 }} />
        </div>

        {/* chips ingrédients */}
        <div style={{ display: "flex", gap: 8, padding: "22px 24px 0" }}>
          <div className="skel" style={{ width: 84, height: 34, borderRadius: 17 }} />
          <div className="skel" style={{ width: 72, height: 34, borderRadius: 17 }} />
          <div className="skel" style={{ width: 96, height: 34, borderRadius: 17 }} />
        </div>
      </div>

      {/* barre d'action */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "14px 24px calc(18px + env(safe-area-inset-bottom, 0px))", background: "#fff", display: "flex", gap: 10 }}>
        <div className="skel" style={{ flex: 1, height: 58, borderRadius: 30 }} />
        <div className="skel" style={{ flex: 1, height: 58, borderRadius: 30 }} />
      </div>
    </div>
  );
}
