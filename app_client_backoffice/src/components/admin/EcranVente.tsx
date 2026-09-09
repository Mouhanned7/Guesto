"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useMemo, useState, useTransition } from "react";
import {
  ajouterArticleCaisse,
  annulerLigne,
  changerQuantiteCaisse,
  encaisserNote,
} from "@/lib/admin-actions";
import { identiteCourante } from "@/components/admin/IdentitePin";
import { laCaisse } from "@/lib/caisse";
import { price } from "@/lib/format";

/**
 * L'ÉCRAN DE VENTE — une vraie caisse, pas une page web.
 *
 * ── Ce qui distingue les deux ─────────────────────────────────────────────
 * Une page web se lit assise, à la souris, avec le temps de chercher. Une
 * caisse se tape DEBOUT, du doigt, avec un client qui attend et du bruit
 * autour. Tout en découle :
 *
 *   · **plein écran, fond sombre** — pas d'en-tête, pas de barre latérale,
 *     rien qui ne serve à encaisser. Le sombre n'est pas un goût : un écran
 *     de comptoir reste allumé douze heures face à une salle, et le blanc
 *     fatigue ;
 *   · **des cibles de 64 px minimum** — la recommandation tactile est de
 *     44 px pour un téléphone tenu en main ; au comptoir, avec les doigts
 *     gras et sans regarder, c'est insuffisant ;
 *   · **trois zones fixes** : le ticket à gauche, la carte à droite, le
 *     paiement en bas. Elles ne bougent JAMAIS. Une caisse s'apprend par la
 *     mémoire du geste, pas par la lecture ;
 *   · **aucun défilement pour encaisser** — le bouton de règlement est
 *     toujours au même endroit, quelle que soit la longueur du ticket.
 *
 * ── Responsive, quand même ────────────────────────────────────────────────
 * Le même écran sert sur un poste fixe de 24 pouces et sur une tablette de
 * salle. Sous 900 px, les trois zones s'empilent : la carte en haut, le
 * ticket en bas — dans cet ordre, parce qu'on tape plus souvent qu'on ne
 * relit. Les classes vivent dans `globals.css`, les media queries n'entrant
 * pas dans un style en ligne.
 *
 * ── L'écran répond au doigt, pas au réseau ───────────────────────────────
 * Chaque appui met à jour le ticket LOCALEMENT, puis l'écriture part derrière.
 * Un aller-retour Supabase coûte 120 à 200 ms : attendre, c'est un caissier
 * qui appuie deux fois. La base reste juge — le montant dû est relu par elle à
 * l'encaissement, jamais additionné ici.
 */

export interface LigneVente {
  id: string;
  nom: string;
  qty: number;
  prixUnitaire: number;
  total: number;
  remise: number;
  offert: boolean;
  annule: boolean;
  note: string;
}

export interface ProduitVente {
  id: string;
  nom: string;
  prix: number;
  categorieId: string | null;
}

const MOYENS: [string, string][] = [
  ["cash", "Espèces"],
  ["card", "Carte"],
  ["cheque_resto", "Chèque resto"],
  ["virement", "Virement"],
];

/** Cible tactile de comptoir. 44 px vaut pour une main ; ici, non. */
const CIBLE = 64;

export default function EcranVente({
  orderId,
  numero,
  tableLabel,
  lignes,
  restant,
  total,
  categories,
  produits,
  encaissable,
}: {
  orderId: string;
  numero: number;
  tableLabel: string;
  lignes: LigneVente[];
  restant: number;
  total: number;
  categories: { id: string; nom: string }[];
  produits: ProduitVente[];
  /** La note peut-elle être réglée ? Faux sur une commande déjà payée. */
  encaissable: boolean;
}) {
  const router = useRouter();
  const [, demarrer] = useTransition();

  const [categorie, setCategorie] = useState<string | null>(categories[0]?.id ?? null);
  const [recherche, setRecherche] = useState("");
  const [moyen, setMoyen] = useState("cash");
  /** Ce que le client tend. Sert au rendu de monnaie, rien d'autre. */
  const [recu, setRecu] = useState("");
  const [message, setMessage] = useState<string | null>(null);

  /** Copie LOCALE du ticket : c'est elle qui répond au doigt. */
  const [local, setLocal] = useState(lignes);
  useEffect(() => setLocal(lignes), [lignes]);

  const visibles = local.filter((l) => !l.annule);
  const totalLocal = visibles.reduce(
    (s, l) => s + (l.offert ? 0 : Math.max(l.total - l.remise, 0)),
    0,
  );

  const grille = useMemo(() => {
    const q = recherche.trim().toLowerCase();
    if (q) return produits.filter((p) => p.nom.toLowerCase().includes(q)).slice(0, 60);
    return produits.filter((p) => p.categorieId === categorie);
  }, [produits, categorie, recherche]);

  const recuNum = Number(recu.replace(",", "."));
  const rendu = Number.isFinite(recuNum) && recuNum > restant ? recuNum - restant : 0;

  const identite = () => {
    const qui = identiteCourante();
    return { serverId: qui?.serverId ?? "", nom: qui?.nom ?? "" };
  };

  const formData = (champs: Record<string, string>) => {
    const f = new FormData();
    const qui = identite();
    f.set("serverId", qui.serverId);
    f.set("nom", qui.nom);
    for (const [k, v] of Object.entries(champs)) f.set(k, v);
    return f;
  };

  /** Ajoute un produit — l'écran bouge d'abord, l'écriture suit. */
  const ajouter = (p: ProduitVente) => {
    setMessage(null);
    const existante = local.find((l) => !l.annule && l.nom === p.nom && !l.offert);
    setLocal((ls) =>
      existante
        ? ls.map((l) =>
            l.id === existante.id
              ? { ...l, qty: l.qty + 1, total: l.prixUnitaire * (l.qty + 1) }
              : l,
          )
        : [
            ...ls,
            {
              // Identifiant provisoire : la relecture le remplacera par celui
              // de la base. Préfixé pour qu'aucune action ne parte dessus.
              id: `local-${p.id}-${Date.now()}`,
              nom: p.nom,
              qty: 1,
              prixUnitaire: p.prix,
              total: p.prix,
              remise: 0,
              offert: false,
              annule: false,
              note: "",
            },
          ],
    );

    demarrer(async () => {
      const r = await ajouterArticleCaisse({}, formData({ orderId, productId: p.id, qty: "1" }));
      if (r.error) setMessage(r.error);
      router.refresh();
    });
  };

  const changerQty = (l: LigneVente, qty: number) => {
    if (l.id.startsWith("local-")) return; // pas encore écrite : on attend
    setMessage(null);
    setLocal((ls) =>
      ls.map((x) => (x.id === l.id ? { ...x, qty, total: x.prixUnitaire * qty } : x)),
    );
    demarrer(async () => {
      const r = await changerQuantiteCaisse({}, formData({ itemId: l.id, qty: String(qty) }));
      if (r.error) setMessage(r.error);
      router.refresh();
    });
  };

  const retirer = (l: LigneVente) => {
    if (l.id.startsWith("local-")) return;
    const motif = window.prompt(
      `Retirer « ${l.nom} » — pourquoi ?\n\nLe motif est obligatoire : il est enregistré au journal avec votre nom.`,
    );
    if (!motif || !motif.trim()) return;
    setMessage(null);
    setLocal((ls) => ls.map((x) => (x.id === l.id ? { ...x, annule: true } : x)));
    demarrer(async () => {
      const r = await annulerLigne({}, formData({ itemId: l.id, motif }));
      if (r.error) setMessage(r.error);
      router.refresh();
    });
  };

  const encaisser = () => {
    setMessage(null);
    // LE TIROIR S'OUVRE À L'APPUI, et seulement pour les espèces. Attendre le
    // retour du serveur ferait rappuyer un caissier qui tend déjà la main.
    if (moyen === "cash") {
      const qui = identiteCourante();
      void laCaisse()?.ouvrirTiroir({
        raison: `encaissement espèces · vente #${numero}${qui ? ` · ${qui.nom}` : ""}`,
      });
    }
    demarrer(async () => {
      const r = await encaisserNote({}, formData({ orderId, moyen, montant: "" }));
      setMessage(r.error ?? r.success ?? null);
      setRecu("");
      router.refresh();
    });
  };

  // ---- Styles communs -----------------------------------------------------
  const touche: React.CSSProperties = {
    minHeight: CIBLE,
    borderRadius: 12,
    border: "none",
    background: "#241F2E",
    color: "#E9E4F0",
    font: "700 15px var(--font)",
    cursor: "pointer",
  };

  return (
    <div className="pos">
      {/* ---- BANDEAU : d'où l'on vient, et sur quoi on tape --------------- */}
      <header className="pos-tete">
        <Link href="/admin/caisse" className="pos-retour" aria-label="Quitter l'écran de vente">
          ←
        </Link>
        <div style={{ minWidth: 0 }}>
          <div style={{ font: "800 17px var(--font)", color: "#fff" }}>
            Vente #{numero} · {tableLabel}
          </div>
          <div style={{ font: "500 12px var(--font)", color: "#9A93A8" }}>
            {visibles.length} ligne{visibles.length > 1 ? "s" : ""}
          </div>
        </div>
        <div style={{ marginLeft: "auto", font: "800 22px var(--font)", color: "#F4682E" }}>
          {price(totalLocal)}
        </div>
      </header>

      <div className="pos-corps">
        {/* ---- LE TICKET ------------------------------------------------- */}
        <section className="pos-ticket">
          <div className="pos-lignes">
            {visibles.length === 0 && (
              <div style={{ padding: 22, font: "500 14px/1.7 var(--font)", color: "#7C748C", textAlign: "center" }}>
                Touchez un produit pour le poser sur le ticket.
              </div>
            )}
            {visibles.map((l) => (
              <div
                key={l.id}
                style={{ display: "flex", alignItems: "center", gap: 10, padding: "10px 12px", borderBottom: "1px solid #241F2E" }}
              >
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ font: "700 14.5px var(--font)", color: "#fff", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                    {l.nom}
                  </div>
                  <div style={{ font: "500 11.5px var(--font)", color: "#9A93A8" }}>
                    {price(l.prixUnitaire)}
                    {l.note && ` · ${l.note}`}
                    {l.offert && " · offert"}
                    {l.remise > 0 && ` · remise ${price(l.remise)}`}
                  </div>
                </div>

                <button
                  type="button"
                  onClick={() => (l.qty > 1 ? changerQty(l, l.qty - 1) : retirer(l))}
                  aria-label={l.qty > 1 ? "Diminuer" : "Retirer la ligne"}
                  style={{ width: 40, height: 40, borderRadius: 10, border: "none", background: "#2E2839", color: "#E9E4F0", font: "700 18px var(--font)", lineHeight: 0, cursor: "pointer" }}
                >
                  −
                </button>
                <span style={{ width: 26, textAlign: "center", font: "800 16px var(--font)", color: "#fff" }}>
                  {l.qty}
                </span>
                <button
                  type="button"
                  onClick={() => changerQty(l, l.qty + 1)}
                  aria-label="Augmenter"
                  style={{ width: 40, height: 40, borderRadius: 10, border: "none", background: "#F4682E", color: "#fff", font: "700 18px var(--font)", lineHeight: 0, cursor: "pointer" }}
                >
                  +
                </button>

                <span style={{ width: 78, textAlign: "right", font: "800 14.5px var(--font)", color: l.offert ? "#5FCF8A" : "#fff" }}>
                  {l.offert ? "Offert" : price(Math.max(l.total - l.remise, 0))}
                </span>
              </div>
            ))}
          </div>

          {/* ---- TOTAUX. Toujours visibles, jamais dans le défilement ----- */}
          <div style={{ borderTop: "1px solid #2E2839", padding: "12px 14px" }}>
            <Ligne label="Total" valeur={price(total)} />
            {restant !== total && <Ligne label="Reste à payer" valeur={price(restant)} accent />}
            {rendu > 0 && <Ligne label="À RENDRE" valeur={price(rendu)} gros />}
          </div>
        </section>

        {/* ---- LA CARTE --------------------------------------------------- */}
        <section className="pos-carte">
          <div className="pos-categories">
            <input
              value={recherche}
              onChange={(e) => setRecherche(e.target.value)}
              placeholder="Chercher…"
              aria-label="Chercher un produit"
              style={{ ...touche, minHeight: 48, background: "#1B1723", color: "#fff", padding: "0 14px", minWidth: 150, flex: "0 0 auto" }}
            />
            {categories.map((c) => (
              <button
                key={c.id}
                type="button"
                onClick={() => {
                  setCategorie(c.id);
                  setRecherche("");
                }}
                style={{
                  ...touche,
                  minHeight: 48,
                  padding: "0 18px",
                  flex: "0 0 auto",
                  background: categorie === c.id && !recherche ? "#F4682E" : "#241F2E",
                  color: categorie === c.id && !recherche ? "#fff" : "#C9C2D6",
                }}
              >
                {c.nom}
              </button>
            ))}
          </div>

          <div className="pos-grille">
            {grille.map((p) => (
              <button
                key={p.id}
                type="button"
                onClick={() => ajouter(p)}
                style={{
                  ...touche,
                  minHeight: 88,
                  padding: "10px 12px",
                  display: "flex",
                  flexDirection: "column",
                  alignItems: "flex-start",
                  justifyContent: "space-between",
                  gap: 6,
                  textAlign: "left",
                }}
              >
                <span style={{ font: "700 14px/1.3 var(--font)", color: "#fff" }}>{p.nom}</span>
                <span style={{ font: "800 15px var(--font)", color: "#F4682E" }}>{price(p.prix)}</span>
              </button>
            ))}
            {grille.length === 0 && (
              <div style={{ gridColumn: "1 / -1", padding: 24, font: "500 14px var(--font)", color: "#7C748C", textAlign: "center" }}>
                Aucun produit ici.
              </div>
            )}
          </div>
        </section>
      </div>

      {/* ---- LE PAIEMENT. Toujours en bas, toujours à la même place ------- */}
      <footer className="pos-pied">
        {message && (
          <div style={{ flex: "1 1 100%", font: "700 12.5px var(--font)", color: "#FFB4A2", paddingBottom: 4 }}>
            {message}
          </div>
        )}

        {MOYENS.map(([id, libelle]) => (
          <button
            key={id}
            type="button"
            onClick={() => setMoyen(id)}
            style={{
              ...touche,
              minHeight: CIBLE,
              padding: "0 16px",
              flex: "0 0 auto",
              background: moyen === id ? "#fff" : "#241F2E",
              color: moyen === id ? "#14111A" : "#C9C2D6",
            }}
          >
            {libelle}
          </button>
        ))}

        {/* REÇU / RENDU — le seul calcul qu'une caisse fait vraiment de tête,
            et celui qu'on rate quand la file s'allonge. */}
        <input
          value={recu}
          onChange={(e) => setRecu(e.target.value)}
          inputMode="decimal"
          placeholder="Reçu"
          aria-label="Montant reçu du client"
          style={{ ...touche, width: 120, background: "#1B1723", color: "#fff", padding: "0 14px", textAlign: "center", font: "800 18px var(--font)", flex: "0 0 auto" }}
        />

        <button
          type="button"
          onClick={encaisser}
          disabled={!encaissable || restant <= 0}
          style={{
            ...touche,
            flex: 1,
            minWidth: 200,
            background: encaissable && restant > 0 ? "#F4682E" : "#2E2839",
            color: encaissable && restant > 0 ? "#fff" : "#7C748C",
            font: "900 18px var(--font)",
            letterSpacing: 1,
          }}
        >
          {restant > 0 ? `ENCAISSER ${price(restant)}` : "NOTE RÉGLÉE"}
        </button>
      </footer>
    </div>
  );
}

function Ligne({
  label,
  valeur,
  accent,
  gros,
}: {
  label: string;
  valeur: string;
  accent?: boolean;
  gros?: boolean;
}) {
  return (
    <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", padding: "3px 0" }}>
      <span style={{ font: `${gros ? 800 : 600} ${gros ? 15 : 13}px var(--font)`, color: gros ? "#5FCF8A" : "#9A93A8" }}>
        {label}
      </span>
      <span
        style={{
          font: `${gros ? 900 : 800} ${gros ? 24 : 17}px var(--font)`,
          color: gros ? "#5FCF8A" : accent ? "#F4682E" : "#fff",
        }}
      >
        {valeur}
      </span>
    </div>
  );
}
