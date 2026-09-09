"use client";

import { useActionState } from "react";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import {
  ouvrirCaisse,
  cloturerCaisse,
  mouvementCaisse,
  type ActionState,
} from "@/lib/admin-actions";
import type { EtatCaisse } from "@/data/admin";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * FOND DE CAISSE ET CLÔTURE Z.
 *
 * Le cœur d'une caisse, et la seule page qui réponde à la question de fin de
 * service : « est-ce que l'argent dans le tiroir correspond aux ventes ? »
 *
 *   OUVERTURE → on déclare la monnaie de départ
 *   RAPPORT X → photographie en cours de service, rejouable, ne clôture rien
 *   RAPPORT Z → clôture numérotée, non rejouable, totaux figés
 *
 * L'ÉCART est le seul chiffre qui compte : `comptées − attendues`. Tout le
 * reste n'est là que pour l'expliquer.
 */

const carte: React.CSSProperties = {
  background: "#fff",
  borderRadius: 18,
  border: "1px solid #ECE8E4",
  padding: 22,
};

const champ: React.CSSProperties = {
  width: "100%",
  height: 46,
  border: "1px solid #E4DFDA",
  borderRadius: 12,
  padding: "0 13px",
  font: "600 15px var(--font)",
  color: "#1A1520",
  background: "#fff",
};

export default function CaisseSession({ etat }: { etat: EtatCaisse }) {
  if (!etat.disponible) {
    return (
      <div style={{ ...carte, background: "#FDF0E3", border: "1px solid #F0DCBC", color: "#8A5A1F", font: "500 13px/1.7 var(--font)" }}>
        La caisse n&apos;est pas encore activée sur votre base. Exécutez le
        patch <b>supabase/caisse-sessions.sql</b>, puis rechargez cette page.
      </div>
    );
  }

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
      {etat.ouverte ? <ServiceEnCours rapport={etat.ouverte} /> : <Ouverture />}
      {etat.historique.length > 0 && <Historique lignes={etat.historique} />}
    </div>
  );
}

function Ouverture() {
  const [action, formAction] = useActionState<ActionState, FormData>(ouvrirCaisse, {});

  return (
    <form action={formAction} style={carte}>
      <div style={{ font: "700 13px var(--font)", color: "#1A1520", letterSpacing: ".03em" }}>
        OUVRIR LE SERVICE
      </div>
      <div style={{ font: "500 12.5px/1.7 var(--font)", color: "#5C5560", margin: "8px 0 16px", maxWidth: 560 }}>
        Comptez la monnaie présente dans le tiroir <b>avant la première
        vente</b>. Sans ce fond de caisse, l&apos;écart de fin de service n&apos;a
        aucun sens : on compterait de l&apos;argent qui n&apos;est pas venu des
        ventes.
      </div>

      <div style={{ display: "flex", gap: 12, alignItems: "flex-end", flexWrap: "wrap" }}>
        <div style={{ maxWidth: 220 }}>
          <label htmlFor="fond" style={{ display: "block", font: "600 12px var(--font)", color: "#5C5560", marginBottom: 6 }}>
            Fond de caisse (DT)
          </label>
          <input id="fond" name="fond" inputMode="decimal" defaultValue="0" placeholder="100" style={champ} />
        </div>
        <SubmitButton
          pendingLabel="Ouverture…"
          style={{ height: 46, padding: "0 22px", borderRadius: 12, border: "none", background: colors.brand, color: "#fff", font: "700 14px var(--font)", cursor: "pointer" }}
        >
          Ouvrir le service
        </SubmitButton>
      </div>

      {action.error && <Note texte={action.error} erreur />}
      {action.success && <Note texte={action.success} />}
    </form>
  );
}

function ServiceEnCours({ rapport }: { rapport: NonNullable<EtatCaisse["ouverte"]> }) {
  const [cloture, clotureAction] = useActionState<ActionState, FormData>(cloturerCaisse, {});
  const [mvt, mvtAction] = useActionState<ActionState, FormData>(mouvementCaisse, {});

  const depuis = new Date(rapport.ouverteLe).toLocaleString("fr-FR", {
    day: "2-digit",
    month: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
  });

  return (
    <>
      {/* ---- RAPPORT X : la photographie du service en cours ------------- */}
      <div style={carte}>
        <div style={{ display: "flex", alignItems: "baseline", gap: 12, flexWrap: "wrap" }}>
          <span style={{ font: "700 13px var(--font)", color: "#1A1520", letterSpacing: ".03em" }}>
            SERVICE EN COURS
          </span>
          <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>ouvert le {depuis}</span>
          <span style={{ marginLeft: "auto", padding: "5px 12px", borderRadius: 20, background: "#E7F6EC", color: "#1F7A4C", font: "700 11.5px var(--font)" }}>
            RAPPORT X · consultable à volonté
          </span>
        </div>

        <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(150px, 1fr))", gap: 14, marginTop: 18 }}>
          <Chiffre label="Ventes" valeur={price(rapport.totalVentes)} />
          <Chiffre label="Commandes" valeur={String(rapport.nbCommandes)} />
          <Chiffre label="Espèces" valeur={price(rapport.totalEspeces)} />
          <Chiffre label="Autres moyens" valeur={price(rapport.totalAutres)} />
        </div>

        {/* Le calcul de ce qui doit être dans le tiroir, posé ligne à ligne :
            c'est en le voyant décomposé qu'on comprend un écart. */}
        <div style={{ marginTop: 18, padding: "14px 16px", borderRadius: 14, background: "#F9F7F5" }}>
          <Ligne label="Fond de caisse" valeur={rapport.fondInitial} />
          <Ligne label="Encaissements en espèces" valeur={rapport.totalEspeces} />
          {/* Le pourboire en espèces est DANS le tiroir : il compte au
              comptage, même s'il ne compte pas au chiffre d'affaires. */}
          {rapport.pourboiresEspeces > 0 && (
            <Ligne label="Pourboires en espèces" valeur={rapport.pourboiresEspeces} />
          )}
          {rapport.entrees > 0 && <Ligne label="Entrées hors vente" valeur={rapport.entrees} />}
          {rapport.sorties > 0 && <Ligne label="Sorties hors vente" valeur={-rapport.sorties} />}
          <div style={{ borderTop: "1px dashed #DCD6D0", margin: "9px 0" }} />
          <Ligne label="Attendu dans le tiroir" valeur={rapport.especesAttendues} fort />
        </div>

        {/* POURBOIRES — à part, jamais mêlés aux ventes : ils ne sont ni du
            chiffre d'affaires, ni soumis à TVA, ni commissionnables. */}
        {rapport.pourboiresTotal > 0 && (
          <div style={{ marginTop: 14, padding: "12px 16px", borderRadius: 14, background: "#F3F7F4" }}>
            <div style={{ font: "700 10.5px var(--font)", color: "#1F7A4C", letterSpacing: ".05em", marginBottom: 6 }}>
              POURBOIRES · HORS CHIFFRE D&apos;AFFAIRES
            </div>
            {rapport.pourboiresEspeces > 0 && (
              <Ligne label="En espèces" valeur={rapport.pourboiresEspeces} />
            )}
            {rapport.pourboiresAutres > 0 && (
              <Ligne label="Autres moyens" valeur={rapport.pourboiresAutres} />
            )}
            <Ligne label="Total à répartir" valeur={rapport.pourboiresTotal} fort />
          </div>
        )}

        {rapport.ventilationTva.length > 0 && (
          <div style={{ marginTop: 14 }}>
            <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", marginBottom: 7 }}>
              TVA COLLECTÉE
            </div>
            {rapport.ventilationTva.map((v) => (
              <div key={v.taux} style={{ display: "flex", gap: 10, font: "500 12.5px var(--font)", color: "#5C5560", marginBottom: 3 }}>
                <span style={{ minWidth: 62 }}>TVA {v.taux}%</span>
                <span style={{ flex: 1 }}>HT {price(v.base_ht)}</span>
                <span style={{ fontWeight: 700, color: "#1A1520" }}>{price(v.tva)}</span>
              </div>
            ))}
          </div>
        )}
      </div>

      {/* ---- Mouvements d'espèces hors vente ------------------------------ */}
      <form action={mvtAction} style={carte}>
        <input type="hidden" name="sessionId" value={rapport.sessionId} />
        <div style={{ font: "700 13px var(--font)", color: "#1A1520", letterSpacing: ".03em" }}>
          MOUVEMENT D&apos;ESPÈCES
        </div>
        <div style={{ font: "500 12.5px/1.7 var(--font)", color: "#5C5560", margin: "8px 0 14px", maxWidth: 560 }}>
          Achat de pain, retrait de pourboire, appoint de monnaie. Sans ces
          lignes, l&apos;écart de ce soir sera incompréhensible — et un écart
          qu&apos;on ne comprend pas est un écart qu&apos;on cesse de regarder.
        </div>

        <div style={{ display: "flex", gap: 10, flexWrap: "wrap", alignItems: "flex-end" }}>
          <select name="sens" defaultValue="sortie" aria-label="Sens du mouvement" style={{ ...champ, width: 130, appearance: "none" }}>
            <option value="sortie">Sortie</option>
            <option value="entree">Entrée</option>
          </select>
          <input name="montant" inputMode="decimal" placeholder="Montant" aria-label="Montant" style={{ ...champ, width: 130 }} />
          <input name="motif" placeholder="Motif — ex. achat de pain" aria-label="Motif" style={{ ...champ, flex: 1, minWidth: 200 }} />
          <SubmitButton
            pendingLabel="…"
            style={{ height: 46, padding: "0 18px", borderRadius: 12, border: "1px solid #DCD6D0", background: "#fff", color: "#5C5560", font: "700 13px var(--font)", cursor: "pointer" }}
          >
            Enregistrer
          </SubmitButton>
        </div>

        {mvt.error && <Note texte={mvt.error} erreur />}
        {mvt.success && <Note texte={mvt.success} />}
      </form>

      {/* ---- CLÔTURE Z ---------------------------------------------------- */}
      <form action={clotureAction} style={{ ...carte, border: "1px solid #F0DCBC", background: "#FFFCF7" }}>
        <input type="hidden" name="sessionId" value={rapport.sessionId} />
        <div style={{ font: "700 13px var(--font)", color: "#8A5A1F", letterSpacing: ".03em" }}>
          CLÔTURER LE SERVICE — RAPPORT Z
        </div>
        <div style={{ font: "500 12.5px/1.7 var(--font)", color: "#8A6A1F", margin: "8px 0 16px", maxWidth: 560 }}>
          <b>Comptez le tiroir</b>, puis saisissez le montant trouvé. Le Z sera
          numéroté, horodaté et <b>non rejouable</b> : ses totaux sont figés au
          moment de la clôture, et ne changeront plus même si une commande est
          modifiée demain.
        </div>

        <div style={{ display: "flex", gap: 12, alignItems: "flex-end", flexWrap: "wrap" }}>
          <div style={{ maxWidth: 220 }}>
            <label htmlFor="comptees" style={{ display: "block", font: "600 12px var(--font)", color: "#5C5560", marginBottom: 6 }}>
              Espèces comptées (DT)
            </label>
            <input id="comptees" name="comptees" inputMode="decimal" placeholder={String(rapport.especesAttendues)} style={champ} />
          </div>
          <input name="note" placeholder="Observation (optionnel)" aria-label="Observation" style={{ ...champ, flex: 1, minWidth: 200 }} />
          <SubmitButton
            pendingLabel="Clôture…"
            confirmTitle="Clôturer le service ?"
            confirm="Le rapport Z sera enregistré définitivement. Il ne peut pas être rejoué ni modifié."
            confirmLabel="Clôturer"
            style={{ height: 46, padding: "0 22px", borderRadius: 12, border: "none", background: "#8A5A1F", color: "#fff", font: "700 14px var(--font)", cursor: "pointer" }}
          >
            Clôturer (Z)
          </SubmitButton>
        </div>

        {cloture.error && <Note texte={cloture.error} erreur />}
        {cloture.success && <Note texte={cloture.success} />}
      </form>
    </>
  );
}

function Historique({ lignes }: { lignes: EtatCaisse["historique"] }) {
  return (
    <div style={carte}>
      <div style={{ font: "700 13px var(--font)", color: "#1A1520", letterSpacing: ".03em", marginBottom: 12 }}>
        DERNIERS RAPPORTS Z
      </div>
      {lignes.map((l) => {
        // Un écart de plus d'un dinar mérite qu'on le regarde ; en dessous,
        // c'est de l'arrondi de monnaie.
        const notable = l.ecart !== null && Math.abs(l.ecart) >= 1;
        return (
          <div
            key={l.id}
            style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 0", borderBottom: "1px solid #F2EFEC", font: "500 13px var(--font)", color: "#5C5560" }}
          >
            <span style={{ font: "700 13px var(--font)", color: "#1A1520", minWidth: 52 }}>
              Z {l.numeroZ}
            </span>
            <span style={{ minWidth: 130 }}>
              {new Date(l.fermeeLe).toLocaleString("fr-FR", {
                day: "2-digit",
                month: "2-digit",
                hour: "2-digit",
                minute: "2-digit",
              })}
            </span>
            <span style={{ flex: 1 }}>{price(l.totalVentes)}</span>
            {l.ecart !== null && (
              <span style={{ font: "700 12.5px var(--font)", color: notable ? "#B23B3B" : "#1F7A4C" }}>
                écart {l.ecart > 0 ? "+" : ""}
                {price(l.ecart)}
              </span>
            )}
          </div>
        );
      })}
    </div>
  );
}

function Chiffre({ label, valeur }: { label: string; valeur: string }) {
  return (
    <div>
      <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em" }}>
        {label.toUpperCase()}
      </div>
      <div style={{ font: "800 22px var(--font)", color: "#1A1520", marginTop: 3 }}>{valeur}</div>
    </div>
  );
}

function Ligne({ label, valeur, fort = false }: { label: string; valeur: number; fort?: boolean }) {
  return (
    <div style={{ display: "flex", justifyContent: "space-between", gap: 12, marginBottom: 4 }}>
      <span style={{ font: `${fort ? 700 : 500} 13px var(--font)`, color: fort ? "#1A1520" : "#5C5560" }}>
        {label}
      </span>
      <span style={{ font: `${fort ? 800 : 600} 13.5px var(--font)`, color: fort ? "#1A1520" : "#5C5560" }}>
        {valeur < 0 ? "−" : ""}
        {price(Math.abs(valeur))}
      </span>
    </div>
  );
}

function Note({ texte, erreur = false }: { texte: string; erreur?: boolean }) {
  return (
    <div
      style={{
        marginTop: 12,
        padding: "10px 13px",
        borderRadius: 11,
        background: erreur ? "#FDECEC" : "#E7F6EC",
        color: erreur ? "#B23B3B" : "#1F7A4C",
        font: "600 12.5px var(--font)",
      }}
    >
      {texte}
    </div>
  );
}
