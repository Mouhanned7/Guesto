"use client";

import { useEffect, useRef, useState, useTransition } from "react";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";
import { deleteCategory, reorderCategories, toggleCategoryActive } from "@/lib/admin-actions";
import type { AdminCategory } from "@/data/admin";
import CategoryForm from "@/components/admin/CategoryForm";

/**
 * Gestion des catégories du menu — créer, renommer, RÉORDONNER, masquer,
 * supprimer.
 *
 * Ce panneau s'affiche À LA PLACE de la grille de produits, quand « Catégories »
 * est sélectionné dans le rail de gauche.
 *
 * L'ordre des lignes est celui que le convive voit sur son téléphone.
 */
export default function CategoryBoard({ categories }: { categories: AdminCategory[] }) {
  const [confirming, setConfirming] = useState<string | null>(null);
  const [, enregistrer] = useTransition();

  /**
   * L'ordre AFFICHÉ, tenu localement pendant le glissement.
   *
   * Les catégories se réordonnaient d'un cran par clic : sur une carte de
   * trente-cinq catégories, remonter la dernière demandait trente-quatre
   * allers-retours, chacun avec son rechargement. On la fait maintenant
   * glisser, et l'écran suit le doigt — l'enregistrement part une seule fois,
   * au relâchement, quand le geste est déjà fini à l'écran.
   */
  const [ordre, setOrdre] = useState(categories);
  // Le serveur reste la référence : après un ajout, un renommage ou un
  // rechargement, on repart de sa liste. Comparaison par identifiants — se
  // resynchroniser sur CHAQUE rendu écraserait le glissement en cours.
  const signature = categories.map((c) => c.id).join(",");
  useEffect(() => {
    setOrdre(categories);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [signature]);

  const [attrape, setAttrape] = useState<string | null>(null);
  const lignes = useRef(new Map<string, HTMLDivElement | null>());

  const persister = (liste: AdminCategory[]) => {
    const fd = new FormData();
    fd.set("ids", liste.map((c) => c.id).join(","));
    enregistrer(() => {
      void reorderCategories(fd);
    });
  };

  /** Déplace une catégorie à un rang donné, en local. */
  const deplacer = (id: string, versRang: number) => {
    setOrdre((liste) => {
      const depuis = liste.findIndex((c) => c.id === id);
      if (depuis < 0 || versRang < 0 || versRang >= liste.length || depuis === versRang) {
        return liste;
      }
      const copie = [...liste];
      const [pris] = copie.splice(depuis, 1);
      copie.splice(versRang, 0, pris);
      return copie;
    });
  };

  /**
   * Glissement au POINTEUR (et non `draggable` HTML5) : les événements
   * pointeur couvrent la souris ET le tactile du même code. Le back-office se
   * consulte aussi sur tablette en salle, où le glisser-déposer HTML5 ne
   * fonctionne tout simplement pas.
   */
  const surDeplacement = (e: React.PointerEvent) => {
    if (!attrape) return;
    // Sous quelle ligne se trouve le doigt ? On compare au CENTRE de chaque
    // ligne : l'échange se fait à mi-parcours, pas au premier pixel — sinon la
    // liste tremblerait au moindre frémissement.
    for (const [id, el] of lignes.current) {
      if (!el || id === attrape) continue;
      const r = el.getBoundingClientRect();
      if (e.clientY >= r.top && e.clientY <= r.bottom) {
        const cible = ordre.findIndex((c) => c.id === id);
        const source = ordre.findIndex((c) => c.id === attrape);
        if (cible < 0 || source < 0) return;
        const milieu = r.top + r.height / 2;
        if ((source < cible && e.clientY > milieu) || (source > cible && e.clientY < milieu)) {
          deplacer(attrape, cible);
        }
        return;
      }
    }
  };

  const relacher = () => {
    if (!attrape) return;
    setAttrape(null);
    persister(ordre);
  };

  /** Clavier : la poignée reste pilotable aux flèches — le glissement ne doit
   *  pas être le SEUL moyen de réordonner. */
  const auClavier = (e: React.KeyboardEvent, id: string, rang: number) => {
    if (e.key !== "ArrowUp" && e.key !== "ArrowDown") return;
    e.preventDefault();
    const versRang = rang + (e.key === "ArrowUp" ? -1 : 1);
    if (versRang < 0 || versRang >= ordre.length) return;
    const copie = [...ordre];
    const [pris] = copie.splice(rang, 1);
    copie.splice(versRang, 0, pris);
    setOrdre(copie);
    persister(copie);
  };

  const hidden = ordre.filter((c) => !c.active).length;

  return (
    <div
      style={{ background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 22px rgba(23,19,28,.05)" }}
      onPointerMove={surDeplacement}
      onPointerUp={relacher}
      onPointerCancel={relacher}
    >
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 14, flexWrap: "wrap" }}>
        <div>
          <div style={{ font: "700 17px var(--font)", color: "#1A1520" }}>Catégories du menu</div>
          <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 3 }}>
            Glissez une ligne par sa poignée pour changer l&apos;ordre — c&apos;est
            celui que vos clients voient.
            {hidden > 0 && ` · ${hidden} masquée${hidden > 1 ? "s" : ""}`}
          </div>
        </div>
        <CategoryForm />
      </div>

      <div style={{ marginTop: 18, display: "flex", flexDirection: "column", gap: 8 }}>
        {ordre.length === 0 && (
          <div style={{ padding: "26px 16px", borderRadius: 14, background: "#FAF8F6", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune catégorie — créez-en une pour organiser votre menu.
          </div>
        )}

        {ordre.map((c, i) => {
          const prise = attrape === c.id;
          return (
            <div
              key={c.id}
              ref={(el) => {
                lignes.current.set(c.id, el);
              }}
              style={{
                display: "flex",
                alignItems: "center",
                gap: 11,
                padding: "10px 12px",
                borderRadius: 14,
                background: prise ? "#FCEAE2" : "#FAF8F6",
                flexWrap: "wrap",
                // Une catégorie masquée reste lisible, mais se voit au premier
                // coup d'œil : c'est le seul écran d'où on peut la ramener.
                opacity: c.active ? 1 : 0.62,
                // La ligne attrapée se soulève : sans ce repère, on ne sait
                // plus laquelle on tient dès qu'il y en a plus de dix.
                boxShadow: prise ? "0 10px 24px rgba(23,19,28,.16)" : "none",
                transform: prise ? "scale(1.01)" : "none",
                transition: prise ? "none" : "transform .12s, box-shadow .12s",
              }}
            >
              {/* POIGNÉE — c'est elle qu'on attrape, pas la ligne entière :
                  sinon viser le crayon ou l'interrupteur déclencherait un
                  glissement à chaque fois. */}
              <button
                type="button"
                aria-label={`Déplacer ${c.name} (flèches haut/bas)`}
                title="Glisser pour réordonner — ou flèches haut/bas"
                onPointerDown={(e) => {
                  (e.target as HTMLElement).setPointerCapture?.(e.pointerId);
                  setAttrape(c.id);
                }}
                onKeyDown={(e) => auClavier(e, c.id, i)}
                style={{
                  width: 26,
                  height: 34,
                  flex: "none",
                  border: "none",
                  borderRadius: 8,
                  background: prise ? "#F3D3C2" : "transparent",
                  color: "#9A9299",
                  cursor: prise ? "grabbing" : "grab",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  // Sans cela, le doigt ferait défiler la page au lieu de
                  // déplacer la ligne.
                  touchAction: "none",
                }}
              >
                <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor">
                  <circle cx="9" cy="5" r="1.6" />
                  <circle cx="15" cy="5" r="1.6" />
                  <circle cx="9" cy="12" r="1.6" />
                  <circle cx="15" cy="12" r="1.6" />
                  <circle cx="9" cy="19" r="1.6" />
                  <circle cx="15" cy="19" r="1.6" />
                </svg>
              </button>

              {c.imageUrl ? (
                /* eslint-disable-next-line @next/next/no-img-element */
                <img loading="lazy" src={c.imageUrl} alt="" style={{ width: 38, height: 38, borderRadius: 11, objectFit: "cover", flex: "none", filter: c.active ? "none" : "grayscale(.7)" }} />
              ) : (
                <span style={{ width: 38, height: 38, borderRadius: 11, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center", fontSize: 17, flex: "none" }}>
                  {c.emoji || "🍽️"}
                </span>
              )}

              <div style={{ flex: "1 1 130px", minWidth: 0 }}>
                <div style={{ display: "flex", alignItems: "center", gap: 7 }}>
                  <span style={{ font: "600 14px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                    {c.name}
                  </span>
                  {!c.active && (
                    <span style={{ padding: "2px 8px", borderRadius: 8, background: "#EDE8E3", color: "#7B7480", font: "600 10px var(--font)", flex: "none" }}>
                      Masquée
                    </span>
                  )}
                </div>
                <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 1 }}>
                  {c.count} produit{c.count > 1 ? "s" : ""}
                </div>
              </div>

              <div style={{ display: "flex", alignItems: "center", gap: 9, flex: "none" }}>
                {/* Interrupteur de visibilité — même geste que pour un produit. */}
                <form action={toggleCategoryActive} style={{ display: "flex" }}>
                  <input type="hidden" name="id" value={c.id} />
                  <input type="hidden" name="active" value={c.active ? "false" : "true"} />
                  <button
                    type="submit"
                    title={
                      c.active
                        ? `Masquer « ${c.name} » : elle disparaît du menu du client avec ses ${c.count} produit${c.count > 1 ? "s" : ""}, rien n'est supprimé.`
                        : `Réafficher « ${c.name} » dans le menu du client.`
                    }
                    aria-label={`Visibilité de ${c.name}`}
                    style={{ width: 38, height: 22, borderRadius: 11, border: "none", cursor: "pointer", padding: 0, background: c.active ? colors.brand : "#D8D1CB", position: "relative", flex: "none" }}
                  >
                    <span style={{ position: "absolute", top: 2, [c.active ? "right" : "left"]: 2, width: 18, height: 18, borderRadius: "50%", background: "#fff" }} />
                  </button>
                </form>

                <CategoryForm category={c} />
                <button
                  type="button"
                  onClick={() => setConfirming(confirming === c.id ? null : c.id)}
                  title={`Supprimer « ${c.name} »`}
                  aria-label={`Supprimer ${c.name}`}
                  style={{ width: 26, height: 26, borderRadius: 9, border: "none", cursor: "pointer", background: "#FDECEC", color: colors.danger, display: "flex", alignItems: "center", justifyContent: "center" }}
                >
                  <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
                    <path d="M4 7h16M9 7V5h6v2M7 7l1 13h8l1-13" />
                  </svg>
                </button>
              </div>

              {confirming === c.id && (
                <div style={{ flexBasis: "100%", padding: "11px 13px", borderRadius: 12, background: "#FDECEC", marginTop: 2 }}>
                  <div style={{ font: "500 12px/1.5 var(--font)", color: "#8C2F2B" }}>
                    {/* Un owner qui supprime « Desserts » redoute de perdre ses
                        12 desserts : on dit explicitement ce qui arrive. */}
                    Supprimer « {c.name} » ?{" "}
                    {c.count > 0
                      ? `Ses ${c.count} produit${c.count > 1 ? "s" : ""} ${c.count > 1 ? "sont conservés" : "est conservé"} et ${c.count > 1 ? "passent" : "passe"} en « sans catégorie ».`
                      : "Elle est vide, rien d'autre ne change."}
                    {c.count > 0 && " Pour la retirer du menu sans y toucher, préférez l'interrupteur."}
                  </div>
                  <div style={{ display: "flex", gap: 8, marginTop: 10 }}>
                    <form action={deleteCategory}>
                      <input type="hidden" name="id" value={c.id} />
                      {/* Confirmation déjà posée par ce bandeau : le bouton
                          n'ajoute que l'état de chargement. */}
                      <SubmitButton
                        pendingLabel="Suppression…"
                        style={{ height: 34, padding: "0 14px", borderRadius: 10, border: "none", background: colors.danger, color: "#fff", font: "700 12px var(--font)" }}
                      >
                        Supprimer
                      </SubmitButton>
                    </form>
                    <button
                      type="button"
                      onClick={() => setConfirming(null)}
                      style={{ height: 34, padding: "0 14px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: "#5C5560", font: "600 12px var(--font)" }}
                    >
                      Annuler
                    </button>
                  </div>
                </div>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
}
