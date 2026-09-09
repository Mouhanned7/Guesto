"use client";

import { useActionState, useState } from "react";
import {
  ajouterArticleCaisse,
  annulerLigne,
  annulerReglement,
  changerQuantiteCaisse,
  chercherProduitCaisse,
  encaisserNote,
  offrirLigne,
  regrouperCommandes,
  remiseLigne,
  remiseNote,
  transfererCommande,
  type ActionState,
} from "@/lib/admin-actions";
import { identiteCourante } from "@/components/admin/IdentitePin";
import { laCaisse } from "@/lib/caisse";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Les gestes de caisse sur une note : remises, plats offerts, annulations,
 * transferts, encaissements.
 *
 * `OrderPanel` est un composant SERVEUR — il ne peut ni tenir un état, ni lire
 * l'identité au PIN dans `sessionStorage`. Tout ce qui demande l'un ou l'autre
 * vit donc ici, dans des îlots clients posés dans le panneau.
 *
 * ── L'identité est posée À L'ENVOI, pas au montage ─────────────────────────
 * Un caissier ouvre souvent la note AVANT de taper son code. Lire l'identité
 * au montage figerait « personne » dans un champ caché, et le journal
 * attribuerait le geste au patron alors que le serveur venait de s'identifier.
 * `poserIdentite` la relit dans le `onSubmit`, juste avant que la Server Action
 * ne lise le formulaire.
 *
 * ── Ce que l'interface ne calcule JAMAIS ───────────────────────────────────
 * Ni le montant restant, ni le plafond d'une remise. Les deux sont relus en
 * base dans la transaction du geste : deux caissiers sur deux postes, ou un
 * double-clic, encaisseraient sinon deux fois la même table.
 */

/** Relit l'identité du PIN et la dépose dans les champs cachés du formulaire. */
function poserIdentite(e: React.FormEvent<HTMLFormElement>) {
  const f = e.currentTarget;
  const qui = identiteCourante();
  const set = (nom: string, v: string) => {
    const champ = f.elements.namedItem(nom);
    if (champ instanceof HTMLInputElement) champ.value = v;
  };
  set("serverId", qui?.serverId ?? "");
  set("nom", qui?.nom ?? "");
}

function ChampsIdentite() {
  return (
    <>
      <input type="hidden" name="serverId" defaultValue="" />
      <input type="hidden" name="nom" defaultValue="" />
    </>
  );
}

const champ: React.CSSProperties = {
  height: 40,
  borderRadius: 11,
  border: "1px solid #E4DFDA",
  background: "#fff",
  padding: "0 11px",
  font: "600 13px var(--font)",
  color: "#1A1520",
  minWidth: 0,
};

const petitBouton: React.CSSProperties = {
  height: 34,
  padding: "0 12px",
  borderRadius: 10,
  border: "1px solid #E4DFDA",
  background: "#fff",
  color: "#5C5560",
  font: "600 11.5px var(--font)",
  cursor: "pointer",
  whiteSpace: "nowrap",
};

function Message({ etat }: { etat: ActionState }) {
  if (!etat.error && !etat.success) return null;
  return (
    <div
      style={{
        marginTop: 8,
        font: "600 11.5px/1.5 var(--font)",
        color: etat.error ? "#B23B3B" : "#1F7A4C",
      }}
    >
      {etat.error ?? etat.success}
    </div>
  );
}

/* =========================================================================
   1. LES GESTES SUR UNE LIGNE
   ========================================================================= */

/**
 * Remise, plat offert, annulation — repliés derrière un seul bouton.
 *
 * Trois boutons visibles en permanence sur chaque article auraient rendu la
 * liste illisible, et surtout : ce sont des gestes RARES. Les cacher d'un
 * niveau les rend délibérés, ce qui est exactement ce qu'on veut d'une remise.
 */
export function GestesLigne({
  itemId,
  nom,
  remise,
  offert,
  annule,
}: {
  itemId: string;
  nom: string;
  remise: number;
  offert: boolean;
  annule: boolean;
}) {
  const [ouvert, setOuvert] = useState(false);
  const [etatRemise, actionRemise] = useActionState<ActionState, FormData>(remiseLigne, {});
  const [etatOffert, actionOffert] = useActionState<ActionState, FormData>(offrirLigne, {});
  const [etatAnnule, actionAnnule] = useActionState<ActionState, FormData>(annulerLigne, {});

  // Déjà annulée : plus rien à faire dessus, et le motif est la seule chose
  // qu'il reste à lire.
  if (annule) return null;

  return (
    <div style={{ marginTop: 8 }}>
      <button
        type="button"
        onClick={() => setOuvert((v) => !v)}
        style={{
          ...petitBouton,
          height: 28,
          padding: "0 10px",
          font: "600 11px var(--font)",
          color: remise > 0 || offert ? colors.brand : "#9A9299",
          border: `1px solid ${remise > 0 || offert ? `${colors.brand}55` : "#E4DFDA"}`,
        }}
      >
        {offert ? "Offert" : remise > 0 ? `Remise ${price(remise)}` : "Remise · Offert · Annuler"}
      </button>

      {ouvert && (
        <div
          style={{
            marginTop: 8,
            padding: 12,
            borderRadius: 12,
            background: "#fff",
            border: "1px solid #EDE9E5",
            display: "flex",
            flexDirection: "column",
            gap: 12,
          }}
        >
          {/* ---- Remise ------------------------------------------------- */}
          <form action={actionRemise} onSubmit={poserIdentite}>
            <ChampsIdentite />
            <input type="hidden" name="itemId" value={itemId} />
            <div style={{ font: "700 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", marginBottom: 6 }}>
              REMISE SUR CETTE LIGNE
            </div>
            <div style={{ display: "flex", gap: 6 }}>
              <select name="mode" defaultValue="montant" aria-label="Type de remise" style={{ ...champ, width: 74, appearance: "none" }}>
                <option value="montant">DT</option>
                <option value="pourcent">%</option>
              </select>
              <input
                name="valeur"
                inputMode="decimal"
                placeholder="0"
                aria-label="Valeur de la remise"
                style={{ ...champ, flex: 1 }}
              />
              <SubmitButton
                pendingLabel="…"
                style={{ ...petitBouton, height: 40, background: colors.brand, color: "#fff", border: "none", font: "700 12px var(--font)" }}
              >
                Appliquer
              </SubmitButton>
            </div>
            <input
              name="motif"
              placeholder="Motif (facultatif)"
              aria-label="Motif de la remise"
              style={{ ...champ, width: "100%", marginTop: 6, font: "500 12px var(--font)" }}
            />
            <Message etat={etatRemise} />
          </form>

          {/* ---- Offert -------------------------------------------------
              Un plat offert n'est PAS une remise à 100 % : c'est un geste
              commercial, et il ne se compte pas dans les mêmes statistiques. */}
          <form action={actionOffert} onSubmit={poserIdentite}>
            <ChampsIdentite />
            <input type="hidden" name="itemId" value={itemId} />
            <input type="hidden" name="offert" value={offert ? "false" : "true"} />
            <SubmitButton
              pendingLabel="…"
              style={{ ...petitBouton, width: "100%", height: 38 }}
            >
              {offert ? "Ne plus offrir ce plat" : "Offrir ce plat"}
            </SubmitButton>
            <Message etat={etatOffert} />
          </form>

          {/* ---- Annulation --------------------------------------------- */}
          <form action={actionAnnule} onSubmit={poserIdentite}>
            <ChampsIdentite />
            <input type="hidden" name="itemId" value={itemId} />
            <div style={{ font: "700 10.5px var(--font)", color: "#B23B3B", letterSpacing: ".05em", marginBottom: 6 }}>
              ANNULER — MOTIF OBLIGATOIRE
            </div>
            <div style={{ display: "flex", gap: 6 }}>
              <input
                name="motif"
                required
                placeholder="Plat renvoyé, erreur de saisie…"
                aria-label={`Motif d'annulation de ${nom}`}
                style={{ ...champ, flex: 1, font: "500 12px var(--font)" }}
              />
              <SubmitButton
                pendingLabel="…"
                confirmTitle={`Annuler « ${nom} » ?`}
                confirm="La ligne sortira de la note et de la cuisine. Le motif est enregistré au journal, avec votre nom."
                confirmLabel="Annuler la ligne"
                abortLabel="Retour"
                style={{ ...petitBouton, height: 40, color: "#B23B3B", border: "1px solid #E7C9C9" }}
              >
                Annuler
              </SubmitButton>
            </div>
            <Message etat={etatAnnule} />
          </form>
        </div>
      )}
    </div>
  );
}

/* =========================================================================
   2. REMISE SUR LA NOTE
   ========================================================================= */

export function RemiseNote({ orderId, remise }: { orderId: string; remise: number }) {
  const [ouvert, setOuvert] = useState(false);
  const [etat, action] = useActionState<ActionState, FormData>(remiseNote, {});

  return (
    <div>
      <button
        type="button"
        onClick={() => setOuvert((v) => !v)}
        style={{
          ...petitBouton,
          width: "100%",
          height: 42,
          color: remise > 0 ? colors.brand : "#5C5560",
          border: `1px solid ${remise > 0 ? `${colors.brand}55` : "#E4DFDA"}`,
          font: "700 12.5px var(--font)",
        }}
      >
        {remise > 0 ? `Remise sur la note : ${price(remise)}` : "Remise sur la note"}
      </button>

      {ouvert && (
        <form
          action={action}
          onSubmit={poserIdentite}
          style={{ marginTop: 8, padding: 12, borderRadius: 12, background: "#fff", border: "1px solid #EDE9E5" }}
        >
          <ChampsIdentite />
          <input type="hidden" name="orderId" value={orderId} />
          <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginBottom: 8 }}>
            Un pourcentage s&apos;applique à ce qui reste dû après les remises de
            ligne, pas au prix catalogue. Saisir <b>0</b> retire la remise.
          </div>
          <div style={{ display: "flex", gap: 6 }}>
            <select name="mode" defaultValue="montant" aria-label="Type de remise" style={{ ...champ, width: 74, appearance: "none" }}>
              <option value="montant">DT</option>
              <option value="pourcent">%</option>
            </select>
            <input name="valeur" inputMode="decimal" placeholder="0" aria-label="Valeur de la remise" style={{ ...champ, flex: 1 }} />
            <SubmitButton
              pendingLabel="…"
              style={{ ...petitBouton, height: 40, background: colors.brand, color: "#fff", border: "none", font: "700 12px var(--font)" }}
            >
              Appliquer
            </SubmitButton>
          </div>
          <input name="motif" placeholder="Motif (facultatif)" aria-label="Motif de la remise" style={{ ...champ, width: "100%", marginTop: 6, font: "500 12px var(--font)" }} />
          <Message etat={etat} />
        </form>
      )}
    </div>
  );
}

/* =========================================================================
   3. ENCAISSEMENT ET PARTAGE DE NOTE
   ========================================================================= */

const MOYENS: [string, string][] = [
  ["cash", "Espèces"],
  ["card", "Carte"],
  ["cheque_resto", "Chèque resto"],
  ["virement", "Virement"],
];

/**
 * Encaisser tout ou partie d'une note, par n'importe quel moyen.
 *
 * ── Les trois façons de partager ───────────────────────────────────────────
 *   · PAR PERSONNE — chaque convive paie SES plats. `order_participants` porte
 *     déjà les noms saisis à table : c'est la base la moins contestée.
 *   · EN PARTS ÉGALES — division par le nombre de convives.
 *   · PAR ARTICLE — on coche des plats, la somme se reporte dans le montant.
 *     C'est une CALCULETTE, pas un état : rien ne marque un plat « payé »,
 *     parce qu'inventer cet état sans le tenir en base laisserait deux
 *     caissiers cocher les mêmes plats. Le garde-fou reste le montant restant,
 *     relu en base à chaque encaissement.
 */
export function Encaissement({
  orderId,
  restant,
  guestCount,
  repartition,
  articles,
}: {
  orderId: string;
  restant: number;
  guestCount: number;
  repartition: { participantId: string | null; nom: string; du: number; regle: number; restant: number }[];
  articles: { id: string; nom: string; total: number }[];
}) {
  const [etat, action] = useActionState<ActionState, FormData>(encaisserNote, {});
  const [montant, setMontant] = useState("");
  const [participant, setParticipant] = useState("");
  const [moyen, setMoyen] = useState("cash");
  const [calculette, setCalculette] = useState(false);
  const [coches, setCoches] = useState<Set<string>>(new Set());

  if (restant <= 0) return null;

  const sommeCochee = articles
    .filter((a) => coches.has(a.id))
    .reduce((s, a) => s + a.total, 0);

  const basculer = (id: string) =>
    setCoches((s) => {
      const n = new Set(s);
      if (n.has(id)) n.delete(id);
      else n.add(id);
      return n;
    });

  const aPartager = repartition.filter((r) => r.restant > 0.0005);

  return (
    <form
      action={action}
      onSubmit={(e) => {
        poserIdentite(e);
        // LE TIROIR S'OUVRE À L'APPUI, et seulement pour les espèces. Attendre
        // le retour du serveur (200 à 400 ms) ferait rappuyer un caissier qui
        // tend déjà la main — et un tiroir qui s'ouvre sur un paiement par
        // carte est l'erreur classique d'une caisse mal réglée.
        if (moyen !== "cash") return;
        const qui = identiteCourante();
        void laCaisse()?.ouvrirTiroir({
          raison: `encaissement espèces${qui ? ` · ${qui.nom}` : ""}`,
        });
      }}
      style={{ padding: 14, borderRadius: 14, background: "#F9F7F5", border: "1px solid #EDE9E5" }}
    >
      <ChampsIdentite />
      <input type="hidden" name="orderId" value={orderId} />
      <input type="hidden" name="participantId" value={participant} />
      <input type="hidden" name="moyen" value={moyen} />

      <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between" }}>
        <span style={{ font: "700 12px var(--font)", color: "#1A1520" }}>Encaisser</span>
        <span style={{ font: "800 15px var(--font)", color: colors.brand }}>
          reste {price(restant)}
        </span>
      </div>

      {/* ---- Moyen de paiement ------------------------------------------ */}
      <div style={{ display: "flex", flexWrap: "wrap", gap: 6, marginTop: 10 }}>
        {MOYENS.map(([id, libelle]) => (
          <button
            key={id}
            type="button"
            onClick={() => setMoyen(id)}
            style={{
              ...petitBouton,
              background: moyen === id ? colors.brand : "#fff",
              color: moyen === id ? "#fff" : "#5C5560",
              border: moyen === id ? "none" : "1px solid #E4DFDA",
              font: "700 11.5px var(--font)",
            }}
          >
            {libelle}
          </button>
        ))}
      </div>

      {/* ---- Partage par personne --------------------------------------- */}
      {aPartager.length > 1 && (
        <>
          <div style={{ font: "700 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "12px 0 6px" }}>
            PART D&apos;UN CONVIVE
          </div>
          <div style={{ display: "flex", flexWrap: "wrap", gap: 6 }}>
            {aPartager.map((r) => {
              const actif = participant === (r.participantId ?? "");
              return (
                <button
                  key={r.participantId ?? "sans"}
                  type="button"
                  onClick={() => {
                    // Sélectionner un convive REMPLIT le montant : c'est le
                    // geste complet, pas une case à cocher de plus.
                    if (actif) {
                      setParticipant("");
                      setMontant("");
                    } else {
                      setParticipant(r.participantId ?? "");
                      setMontant(r.restant.toFixed(3));
                    }
                  }}
                  style={{
                    ...petitBouton,
                    background: actif ? "#FCEAE2" : "#fff",
                    color: actif ? colors.brand : "#5C5560",
                    border: `1px solid ${actif ? `${colors.brand}55` : "#E4DFDA"}`,
                  }}
                >
                  {r.nom} · {price(r.restant)}
                </button>
              );
            })}
          </div>
        </>
      )}

      {/* ---- Raccourcis -------------------------------------------------- */}
      <div style={{ display: "flex", flexWrap: "wrap", gap: 6, marginTop: 12 }}>
        <button type="button" onClick={() => setMontant(restant.toFixed(3))} style={petitBouton}>
          Tout ({price(restant)})
        </button>
        {guestCount > 1 && (
          <button
            type="button"
            onClick={() => setMontant((restant / guestCount).toFixed(3))}
            style={petitBouton}
          >
            ÷ {guestCount} ({price(restant / guestCount)})
          </button>
        )}
        <button type="button" onClick={() => setCalculette((v) => !v)} style={petitBouton}>
          Par article
        </button>
      </div>

      {/* ---- Calculette par article -------------------------------------- */}
      {calculette && (
        <div style={{ marginTop: 10, padding: 10, borderRadius: 11, background: "#fff", border: "1px solid #EDE9E5" }}>
          <div style={{ font: "500 11px/1.5 var(--font)", color: "#9A9299", marginBottom: 8 }}>
            Cochez les plats à régler maintenant : la somme se reporte dans le
            montant. Rien n&apos;est marqué « payé » article par article — c&apos;est le
            montant restant qui fait foi.
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: 5, maxHeight: 190, overflowY: "auto" }}>
            {articles.map((a) => (
              <label key={a.id} style={{ display: "flex", alignItems: "center", gap: 8, font: "500 12px var(--font)", color: "#1A1520", cursor: "pointer" }}>
                <input type="checkbox" checked={coches.has(a.id)} onChange={() => basculer(a.id)} />
                <span style={{ flex: 1, minWidth: 0, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                  {a.nom}
                </span>
                <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>{price(a.total)}</span>
              </label>
            ))}
          </div>
          <button
            type="button"
            onClick={() => setMontant(sommeCochee.toFixed(3))}
            disabled={sommeCochee <= 0}
            style={{ ...petitBouton, width: "100%", marginTop: 9, opacity: sommeCochee > 0 ? 1 : 0.5 }}
          >
            Reporter {price(sommeCochee)}
          </button>
        </div>
      )}

      {/* ---- Montant, pourboire et validation ----------------------------
          Le pourboire est un champ À PART, jamais ajouté au montant : la base
          refuse tout règlement supérieur à ce qui reste dû, et c'est ce refus
          qui empêche d'encaisser deux fois la même table. Un client qui laisse
          50 sur une note de 46 saisit 46 et 4. */}
      <div style={{ display: "flex", gap: 6, marginTop: 12 }}>
        <input
          name="montant"
          inputMode="decimal"
          value={montant}
          onChange={(e) => setMontant(e.target.value)}
          placeholder={`${restant.toFixed(3)} (tout)`}
          aria-label="Montant encaissé"
          style={{ ...champ, flex: 1 }}
        />
        <input
          name="pourboire"
          inputMode="decimal"
          placeholder="Pourboire"
          aria-label="Pourboire laissé par le client"
          title="Ce que le client laisse en plus. Hors chiffre d'affaires et hors TVA."
          style={{ ...champ, width: 92 }}
        />
        <SubmitButton
          pendingLabel="…"
          style={{ ...petitBouton, height: 40, background: colors.brand, color: "#fff", border: "none", font: "700 12.5px var(--font)" }}
        >
          Encaisser
        </SubmitButton>
      </div>
      <Message etat={etat} />
    </form>
  );
}

/** Annuler un règlement saisi par erreur — motif obligatoire. */
export function AnnulerReglement({ paymentId }: { paymentId: string }) {
  const [ouvert, setOuvert] = useState(false);
  const [etat, action] = useActionState<ActionState, FormData>(annulerReglement, {});

  if (!ouvert)
    return (
      <button
        type="button"
        onClick={() => setOuvert(true)}
        style={{ ...petitBouton, height: 24, padding: "0 8px", font: "600 10.5px var(--font)", color: "#B23B3B", border: "1px solid #E7C9C9" }}
      >
        Annuler
      </button>
    );

  return (
    <form action={action} onSubmit={poserIdentite} style={{ display: "flex", gap: 5, width: "100%", marginTop: 5 }}>
      <ChampsIdentite />
      <input type="hidden" name="paymentId" value={paymentId} />
      <input name="motif" required placeholder="Motif" aria-label="Motif de l'annulation" style={{ ...champ, flex: 1, height: 32, font: "500 11.5px var(--font)" }} />
      <SubmitButton pendingLabel="…" style={{ ...petitBouton, height: 32, color: "#B23B3B", border: "1px solid #E7C9C9" }}>
        Valider
      </SubmitButton>
      <Message etat={etat} />
    </form>
  );
}

/* =========================================================================
   4. TRANSFERT ET REGROUPEMENT
   ========================================================================= */

export function TransfertNote({
  orderId,
  tableActuelle,
  tables,
  autresCommandes,
}: {
  orderId: string;
  tableActuelle: string;
  tables: { id: string; label: string }[];
  autresCommandes: { id: string; libelle: string }[];
}) {
  const [ouvert, setOuvert] = useState(false);
  const [etatT, actionT] = useActionState<ActionState, FormData>(transfererCommande, {});
  const [etatR, actionR] = useActionState<ActionState, FormData>(regrouperCommandes, {});

  return (
    <div>
      <button
        type="button"
        onClick={() => setOuvert((v) => !v)}
        style={{ ...petitBouton, width: "100%", height: 42, font: "700 12.5px var(--font)" }}
      >
        Déplacer ou regrouper
      </button>

      {ouvert && (
        <div style={{ marginTop: 8, padding: 12, borderRadius: 12, background: "#fff", border: "1px solid #EDE9E5", display: "flex", flexDirection: "column", gap: 14 }}>
          {/* ---- Déplacer ------------------------------------------------ */}
          <form action={actionT} onSubmit={poserIdentite}>
            <ChampsIdentite />
            <input type="hidden" name="orderId" value={orderId} />
            <div style={{ font: "700 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", marginBottom: 6 }}>
              DÉPLACER VERS UNE AUTRE TABLE
            </div>
            <div style={{ display: "flex", gap: 6 }}>
              <select name="tableId" defaultValue="" aria-label="Table de destination" style={{ ...champ, flex: 1, appearance: "none" }}>
                <option value="" disabled>
                  Table… (actuelle : {tableActuelle})
                </option>
                {tables.map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.label}
                  </option>
                ))}
              </select>
              <SubmitButton pendingLabel="…" style={{ ...petitBouton, height: 40 }}>
                Déplacer
              </SubmitButton>
            </div>
            <Message etat={etatT} />
          </form>

          {/* ---- Regrouper ----------------------------------------------- */}
          {autresCommandes.length > 0 && (
            <form action={actionR} onSubmit={poserIdentite}>
              <ChampsIdentite />
              <input type="hidden" name="cible" value={orderId} />
              <div style={{ font: "700 10.5px var(--font)", color: "#9A9299", letterSpacing: ".05em", marginBottom: 6 }}>
                RATTACHER D&apos;AUTRES COMMANDES À CELLE-CI
              </div>
              <div style={{ display: "flex", flexDirection: "column", gap: 5, maxHeight: 160, overflowY: "auto", marginBottom: 8 }}>
                {autresCommandes.map((c) => (
                  <label key={c.id} style={{ display: "flex", alignItems: "center", gap: 8, font: "500 12px var(--font)", color: "#1A1520", cursor: "pointer" }}>
                    <input type="checkbox" name="sources" value={c.id} />
                    <span>{c.libelle}</span>
                  </label>
                ))}
              </div>
              <SubmitButton
                pendingLabel="…"
                confirmTitle="Regrouper ces commandes ?"
                confirm="Leurs articles et leurs convives passent sur cette note, et elles disparaissent. Les tables libérées redeviennent disponibles. Une commande portant déjà un règlement sera refusée."
                confirmLabel="Regrouper"
                abortLabel="Retour"
                style={{ ...petitBouton, width: "100%", height: 40 }}
              >
                Regrouper
              </SubmitButton>
              <Message etat={etatR} />
            </form>
          )}
        </div>
      )}
    </div>
  );
}

/* =========================================================================
   5. ÉDITER LES LIGNES DEPUIS LA CAISSE
   ========================================================================= */

/**
 * Corriger la quantité d'une ligne — deux boutons, rien de plus.
 *
 * La quantité envoyée est ABSOLUE, jamais un incrément : deux appuis rapides
 * au comptoir ne peuvent pas se dédoubler. C'est la même règle que dans l'App
 * Serveur, et c'est aussi ce qui rendra ces gestes rejouables le jour où la
 * caisse travaillera hors ligne.
 *
 * Il n'y a PAS de bouton qui descend à zéro : retirer un plat déjà envoyé
 * passe par « Annuler la ligne », avec motif. La base le refuse aussi, et son
 * message nomme le bon geste.
 */
export function QuantiteLigne({
  itemId,
  qty,
}: {
  itemId: string;
  qty: number;
}) {
  const [etat, action] = useActionState<ActionState, FormData>(changerQuantiteCaisse, {});

  const pas = (n: number) => (
    <form action={action} onSubmit={poserIdentite} style={{ display: "inline-flex" }}>
      <ChampsIdentite />
      <input type="hidden" name="itemId" value={itemId} />
      <input type="hidden" name="qty" value={n} />
      <SubmitButton
        pendingLabel="·"
        aria-label={n > qty ? "Augmenter la quantité" : "Diminuer la quantité"}
        style={{
          width: 26,
          height: 26,
          borderRadius: 8,
          border: "1px solid #E4DFDA",
          background: "#fff",
          color: "#5C5560",
          font: "700 14px var(--font)",
          lineHeight: 0,
          cursor: "pointer",
          padding: 0,
        }}
      >
        {n > qty ? "+" : "−"}
      </SubmitButton>
    </form>
  );

  return (
    <span style={{ display: "inline-flex", alignItems: "center", gap: 6, marginTop: 8 }}>
      {qty > 1 && pas(qty - 1)}
      {pas(qty + 1)}
      {etat.error && (
        <span style={{ font: "600 11px var(--font)", color: "#B23B3B" }}>{etat.error}</span>
      )}
    </span>
  );
}

/**
 * Ajouter un produit à une note ouverte — le café oublié, la deuxième tournée.
 *
 * ── Le prix ne traverse pas le navigateur ─────────────────────────────────
 * Le formulaire n'envoie qu'un identifiant de produit. Le prix affiché ici sert
 * à choisir, pas à facturer : `caisse_ajouter_article` le relit dans la carte
 * au moment de l'écriture. Les deux peuvent différer d'une seconde — une offre
 * qui vient d'expirer — et c'est la base qui a raison.
 *
 * La recherche part à deux caractères et se déclenche à la frappe : une liste
 * déroulante de toute la carte serait inutilisable au comptoir, et charger 600
 * produits pour en ajouter un serait absurde.
 */
export function AjouterArticle({ orderId }: { orderId: string }) {
  const [ouvert, setOuvert] = useState(false);
  const [q, setQ] = useState("");
  const [resultats, setResultats] = useState<
    { id: string; nom: string; prix: number; categorie: string }[]
  >([]);
  const [choisi, setChoisi] = useState<{ id: string; nom: string } | null>(null);
  const [etat, action] = useActionState<ActionState, FormData>(ajouterArticleCaisse, {});

  const chercher = (valeur: string) => {
    setQ(valeur);
    setChoisi(null);
    if (valeur.trim().length < 2) {
      setResultats([]);
      return;
    }
    // Pas de anti-rebond : la requête est bornée à 12 lignes et le comptoir
    // tape lentement. Un `debounce` ajouterait un délai perçu pour économiser
    // des requêtes qui ne coûtent rien.
    void chercherProduitCaisse(valeur).then(setResultats);
  };

  return (
    <div>
      <button
        type="button"
        onClick={() => setOuvert((v) => !v)}
        style={{ ...petitBouton, width: "100%", height: 42, font: "700 12.5px var(--font)" }}
      >
        Ajouter un produit à la note
      </button>

      {ouvert && (
        <form
          action={action}
          onSubmit={poserIdentite}
          style={{ marginTop: 8, padding: 12, borderRadius: 12, background: "#fff", border: "1px solid #EDE9E5" }}
        >
          <ChampsIdentite />
          <input type="hidden" name="orderId" value={orderId} />
          <input type="hidden" name="productId" value={choisi?.id ?? ""} />

          <input
            value={q}
            onChange={(e) => chercher(e.target.value)}
            placeholder="Chercher un plat…"
            aria-label="Chercher un produit"
            style={{ ...champ, width: "100%" }}
          />

          {!choisi && resultats.length > 0 && (
            <div style={{ display: "flex", flexDirection: "column", gap: 3, marginTop: 8, maxHeight: 190, overflowY: "auto" }}>
              {resultats.map((r) => (
                <button
                  key={r.id}
                  type="button"
                  onClick={() => {
                    setChoisi({ id: r.id, nom: r.nom });
                    setQ(r.nom);
                    setResultats([]);
                  }}
                  style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10, padding: "9px 11px", borderRadius: 10, border: "none", background: "#F9F7F5", cursor: "pointer", textAlign: "left" }}
                >
                  <span style={{ minWidth: 0 }}>
                    <span style={{ display: "block", font: "600 12.5px var(--font)", color: "#1A1520" }}>{r.nom}</span>
                    {r.categorie && (
                      <span style={{ display: "block", font: "500 10.5px var(--font)", color: "#9A9299" }}>{r.categorie}</span>
                    )}
                  </span>
                  <span style={{ font: "700 12px var(--font)", color: colors.brand, flex: "none" }}>{price(r.prix)}</span>
                </button>
              ))}
            </div>
          )}

          <div style={{ display: "flex", gap: 6, marginTop: 8 }}>
            <input
              name="qty"
              inputMode="numeric"
              defaultValue="1"
              aria-label="Quantité"
              style={{ ...champ, width: 66, textAlign: "center" }}
            />
            <input
              name="note"
              placeholder="Type, suppléments (facultatif)"
              aria-label="Type et suppléments"
              style={{ ...champ, flex: 1, font: "500 12px var(--font)" }}
            />
          </div>

          <SubmitButton
            pendingLabel="Ajout…"
            style={{ ...petitBouton, width: "100%", height: 40, marginTop: 8, background: choisi ? colors.brand : "#EDE9E5", color: choisi ? "#fff" : "#9A9299", border: "none", font: "700 12.5px var(--font)" }}
          >
            {choisi ? `Ajouter ${choisi.nom}` : "Choisissez un produit"}
          </SubmitButton>
          <Message etat={etat} />
        </form>
      )}
    </div>
  );
}
