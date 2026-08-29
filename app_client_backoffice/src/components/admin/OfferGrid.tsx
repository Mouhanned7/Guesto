"use client";

import Link from "next/link";
import { useEffect, useRef, useState, useTransition } from "react";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { reorderOffers, toggleProductAvailability, toggleProductOffer } from "@/lib/admin-actions";
import type { AdminProduct } from "@/data/admin";

/**
 * La grille des OFFRES, réordonnable au glisser.
 *
 * Extraite de la page (qui est un composant serveur) pour une seule raison :
 * le glissement demande de l'état local, donc un composant client. Les cartes
 * sont identiques à celles des autres vues du menu — seules les deux flèches
 * ont laissé place à une poignée.
 *
 * Même mécanique que `CategoryBoard`, et pour les mêmes raisons : événements
 * pointeur (le glisser-déposer HTML5 est inerte au tactile, et la carte se
 * règle aussi sur tablette), poignée dédiée, clavier conservé, échange à
 * mi-parcours.
 */
export default function OfferGrid({
  offers,
  restaurantColor,
}: {
  /** Les offres DANS L'ORDRE VU PAR LE CLIENT — la première est celle de l'accueil. */
  offers: AdminProduct[];
  restaurantColor?: string;
}) {
  const [, enregistrer] = useTransition();

  const [ordre, setOrdre] = useState(offers);
  // Le serveur reste la référence. Comparaison par identifiants : se
  // resynchroniser à chaque rendu écraserait le glissement en cours.
  const signature = offers.map((p) => p.id).join(",");
  useEffect(() => {
    setOrdre(offers);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [signature]);

  const [attrape, setAttrape] = useState<string | null>(null);
  const cartes = useRef(new Map<string, HTMLDivElement | null>());

  const persister = (liste: AdminProduct[]) => {
    const fd = new FormData();
    fd.set("ids", liste.map((p) => p.id).join(","));
    enregistrer(() => {
      void reorderOffers(fd);
    });
  };

  const deplacer = (id: string, versRang: number) =>
    setOrdre((liste) => {
      const depuis = liste.findIndex((p) => p.id === id);
      if (depuis < 0 || versRang < 0 || versRang >= liste.length || depuis === versRang) return liste;
      const copie = [...liste];
      const [pris] = copie.splice(depuis, 1);
      copie.splice(versRang, 0, pris);
      return copie;
    });

  /**
   * Grille et non liste : on compare au CENTRE de la carte visée, sur les deux
   * axes. Dans une liste verticale la hauteur suffisait ; ici deux cartes
   * peuvent partager la même bande horizontale.
   */
  const surDeplacement = (e: React.PointerEvent) => {
    if (!attrape) return;
    for (const [id, el] of cartes.current) {
      if (!el || id === attrape) continue;
      const r = el.getBoundingClientRect();
      if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) {
        continue;
      }
      const cible = ordre.findIndex((p) => p.id === id);
      const source = ordre.findIndex((p) => p.id === attrape);
      if (cible < 0 || source < 0) return;
      // Mi-parcours : sans ce seuil, la grille tremblerait au moindre
      // frémissement du doigt sur la frontière entre deux cartes.
      const dansLaSecondeMoitie =
        e.clientX > r.left + r.width / 2 || e.clientY > r.top + r.height / 2;
      if ((source < cible && dansLaSecondeMoitie) || (source > cible && !dansLaSecondeMoitie)) {
        deplacer(attrape, cible);
      }
      return;
    }
  };

  const relacher = () => {
    if (!attrape) return;
    setAttrape(null);
    persister(ordre);
  };

  /** Clavier : le glissement ne doit pas être le SEUL moyen de réordonner. */
  const auClavier = (e: React.KeyboardEvent, rang: number) => {
    if (e.key !== "ArrowLeft" && e.key !== "ArrowRight") return;
    e.preventDefault();
    const versRang = rang + (e.key === "ArrowLeft" ? -1 : 1);
    if (versRang < 0 || versRang >= ordre.length) return;
    const copie = [...ordre];
    const [pris] = copie.splice(rang, 1);
    copie.splice(versRang, 0, pris);
    setOrdre(copie);
    persister(copie);
  };

  return (
    <div
      style={{ display: "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18 }}
      onPointerMove={surDeplacement}
      onPointerUp={relacher}
      onPointerCancel={relacher}
    >
      {ordre.map((p, rang) => {
        const prise = attrape === p.id;
        return (
          <div
            key={p.id}
            ref={(el) => {
              cartes.current.set(p.id, el);
            }}
            style={{
              position: "relative",
              background: "#fff",
              borderRadius: 18,
              overflow: "hidden",
              boxShadow: prise ? "0 16px 34px rgba(23,19,28,.22)" : "0 8px 22px rgba(23,19,28,.05)",
              opacity: p.available ? 1 : 0.82,
              transform: prise ? "scale(1.02)" : "none",
              transition: prise ? "none" : "transform .12s, box-shadow .12s",
              zIndex: prise ? 2 : 1,
            }}
          >
            <Link
              href={`/admin/menu?cat=offres&produit=${p.id}`}
              style={{ display: "block", height: 120, position: "relative" }}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                loading="lazy"
                decoding="async"
                src={p.image}
                alt={p.name}
                style={{ width: "100%", height: "100%", objectFit: "cover", filter: p.available ? "none" : "grayscale(.7)" }}
              />
              <span style={{ position: "absolute", top: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: p.available ? "#E7F6EC" : "#F0EDEA", color: p.available ? "#1F9D5B" : "#8b8490", font: "600 10px var(--font)" }}>
                {p.available ? "Actif" : "Inactif"}
              </span>
              <span style={{ position: "absolute", bottom: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: restaurantColor ?? colors.brand, color: "#fff", font: "700 10px var(--font)" }}>
                {p.badge || "Offre"}
              </span>
              <span style={{ position: "absolute", top: 12, right: 12, padding: "4px 10px", borderRadius: 9, background: "rgba(23,19,28,.55)", color: "#fff", font: "600 10px var(--font)" }}>
                Modifier
              </span>
            </Link>

            {/* POIGNÉE — c'est elle qu'on attrape. Attraper la carte entière
                aurait déclenché un glissement en visant l'étoile, la photo ou
                l'interrupteur. */}
            <button
              type="button"
              aria-label={`Déplacer ${p.name} (flèches gauche/droite)`}
              title="Glisser pour réordonner — ou flèches gauche/droite"
              onPointerDown={(e) => {
                (e.target as HTMLElement).setPointerCapture?.(e.pointerId);
                setAttrape(p.id);
              }}
              onKeyDown={(e) => auClavier(e, rang)}
              style={{
                position: "absolute",
                top: 84,
                left: 12,
                width: 34,
                height: 34,
                borderRadius: "50%",
                border: "none",
                padding: 0,
                background: prise ? colors.brand : "#fff",
                color: prise ? "#fff" : "#5C5560",
                boxShadow: "0 4px 12px rgba(23,19,28,.18)",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                cursor: prise ? "grabbing" : "grab",
                // Sans cela, le doigt ferait défiler la page au lieu de
                // déplacer la carte.
                touchAction: "none",
              }}
            >
              <svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor">
                <circle cx="9" cy="5" r="1.7" />
                <circle cx="15" cy="5" r="1.7" />
                <circle cx="9" cy="12" r="1.7" />
                <circle cx="15" cy="12" r="1.7" />
                <circle cx="9" cy="19" r="1.7" />
                <circle cx="15" cy="19" r="1.7" />
              </svg>
            </button>

            {/* Étoile — sortie des offres, en un appui. Hors du lien : un
                bouton ne s'imbrique pas dans un <a>. */}
            <form action={toggleProductOffer} style={{ position: "absolute", top: 84, right: 12 }}>
              <input type="hidden" name="id" value={p.id} />
              <input type="hidden" name="offer" value="false" />
              <button
                type="submit"
                title={`Retirer « ${p.name} » des offres — le badge et le prix promo sont effacés, le prix normal revient.`}
                aria-label={`Retirer ${p.name} des offres`}
                style={{ width: 34, height: 34, borderRadius: "50%", border: "none", cursor: "pointer", padding: 0, background: colors.brand, boxShadow: "0 4px 12px rgba(23,19,28,.18)", display: "flex", alignItems: "center", justifyContent: "center" }}
              >
                <svg width="17" height="17" viewBox="0 0 24 24" fill="#fff" stroke="#fff" strokeWidth="1.9" strokeLinejoin="round">
                  <path d="M12 3l2.7 5.6 6.1.8-4.5 4.3 1.1 6.1L12 16.9l-5.4 2.9 1.1-6.1L3.2 9.4l6.1-.8z" />
                </svg>
              </button>
            </form>

            <div style={{ padding: 14 }}>
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "start", gap: 8 }}>
                <div style={{ font: "600 14px var(--font)", color: "#1A1520", flex: 1, minWidth: 0 }}>{p.name}</div>
                <form action={toggleProductAvailability}>
                  <input type="hidden" name="id" value={p.id} />
                  <input type="hidden" name="available" value={p.available ? "false" : "true"} />
                  <button
                    type="submit"
                    title={p.available ? "Rendre inactif (le produit reste conservé)" : "Réactiver le produit"}
                    aria-label={`Disponibilité de ${p.name}`}
                    style={{ width: 38, height: 22, borderRadius: 11, border: "none", cursor: "pointer", padding: 0, background: p.available ? colors.brand : "#D8D1CB", position: "relative", flex: "none" }}
                  >
                    <span style={{ position: "absolute", top: 2, [p.available ? "right" : "left"]: 2, width: 18, height: 18, borderRadius: "50%", background: "#fff" }} />
                  </button>
                </form>
              </div>

              <div style={{ display: "flex", alignItems: "center", gap: 8, marginTop: 6 }}>
                {p.promoPrice !== null ? (
                  <>
                    <span style={{ font: "700 15px var(--font)", color: colors.brand }}>{price(p.promoPrice)}</span>
                    <span style={{ font: "500 12px var(--font)", color: "#B0A8AE", textDecoration: "line-through" }}>{price(p.price)}</span>
                  </>
                ) : (
                  <span style={{ font: "700 15px var(--font)", color: colors.brand }}>{price(p.price)}</span>
                )}
              </div>

              {/* La position, sans bouton : elle se change en faisant glisser
                  la carte. La 1re est celle de l'encart d'accueil du client. */}
              <div style={{ display: "flex", alignItems: "center", gap: 8, marginTop: 10, paddingTop: 10, borderTop: "1px solid #F1EDE9" }}>
                <span
                  title={
                    rang === 0
                      ? "Cette promo est celle affichée sur l'accueil de l'app client."
                      : `${rang + 1}e offre dans la liste vue par le client.`
                  }
                  style={{ padding: "4px 9px", borderRadius: 8, background: rang === 0 ? colors.brand : "#F2EFEC", color: rang === 0 ? "#fff" : "#7B7480", font: "700 10px var(--font)" }}
                >
                  {rang === 0 ? "1re · accueil client" : `N° ${rang + 1}`}
                </span>
              </div>
            </div>
          </div>
        );
      })}
    </div>
  );
}
