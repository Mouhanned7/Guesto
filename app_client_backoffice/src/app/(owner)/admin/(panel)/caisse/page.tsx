import CaisseSession from "@/components/admin/CaisseSession";
import { getEtatCaisse } from "@/data/admin";

/**
 * Caisse : fond de caisse, rapport X, clôture Z.
 *
 * C'est la page qui répond à la seule question de fin de service — « est-ce
 * que l'argent dans le tiroir correspond aux ventes ? » — et sans laquelle
 * Guesto reste un système de prise de commande plutôt qu'une caisse.
 */
export default async function CaissePage() {
  const etat = await getEtatCaisse();

  return (
    <div style={{ maxWidth: 900 }}>
      <div style={{ marginBottom: 18 }}>
        <h1 style={{ margin: 0, font: "700 22px var(--font)", color: "#1A1520" }}>Caisse</h1>
        <p style={{ margin: "6px 0 0", font: "500 13px/1.7 var(--font)", color: "#5C5560", maxWidth: 640 }}>
          Ouvrez le service en déclarant votre fond de caisse, suivez les ventes
          en temps réel avec le <b>rapport X</b>, puis clôturez avec le{" "}
          <b>rapport Z</b> — numéroté, figé, et qui fait foi.
        </p>
      </div>

      <CaisseSession etat={etat} />
    </div>
  );
}
