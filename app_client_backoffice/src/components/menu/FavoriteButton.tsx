"use client";

import { useState, useTransition } from "react";
import { toggleFavorite } from "@/lib/favorite-actions";
import { colors } from "@/lib/theme";
import Icon from "@/components/ui/Icon";

/**
 * Bouton cœur persistant : bascule le favori en base (Supabase) avec un
 * retour optimiste. Deux variantes visuelles selon l'emplacement.
 */
export default function FavoriteButton({
  productId,
  initialFavorite,
  variant = "chip",
  onError,
}: {
  productId: string;
  initialFavorite: boolean;
  variant?: "chip" | "cta";
  onError?: (msg: string) => void;
}) {
  const [fav, setFav] = useState(initialFavorite);
  const [pending, start] = useTransition();

  const handleClick = (e: React.MouseEvent) => {
    // Dans une carte cliquable (lien), ne pas déclencher la navigation.
    e.preventDefault();
    e.stopPropagation();
    if (pending) return;

    const next = !fav;
    setFav(next); // optimiste
    start(async () => {
      const res = await toggleFavorite(productId);
      if (res.error) {
        setFav(!next); // rollback
        onError?.(res.error);
      } else if (typeof res.favorite === "boolean") {
        setFav(res.favorite);
      }
    });
  };

  if (variant === "cta") {
    return (
      <button
        type="button"
        onClick={handleClick}
        aria-label={fav ? "Retirer des favoris" : "Ajouter aux favoris"}
        aria-pressed={fav}
        style={{
          width: 58,
          height: 58,
          flex: "none",
          borderRadius: 18,
          border: `1.5px solid ${colors.brand}`,
          background: fav ? colors.brand : "#FFF3EE",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          transition: "background .2s",
        }}
      >
        <Icon name={fav ? "heart" : "heartOutline"} size={22} color={fav ? "#fff" : colors.brand} />
      </button>
    );
  }

  // variant "chip" — pastille en overlay sur une carte
  return (
    <button
      type="button"
      onClick={handleClick}
      aria-label={fav ? "Retirer des favoris" : "Ajouter aux favoris"}
      aria-pressed={fav}
      style={{
        width: 30,
        height: 30,
        borderRadius: "50%",
        background: fav ? colors.brand : "rgba(0,0,0,.28)",
        backdropFilter: "blur(4px)",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        transition: "background .2s, transform .1s",
        transform: pending ? "scale(0.9)" : "scale(1)",
      }}
    >
      <Icon name={fav ? "heart" : "heartOutline"} size={15} color="#fff" />
    </button>
  );
}
