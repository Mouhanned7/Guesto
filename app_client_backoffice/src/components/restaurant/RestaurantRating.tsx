"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { submitRating } from "@/lib/rating-actions";

/**
 * Note du restaurant, posée là où le client la cherche : sur la fiche du
 * restaurant, entre les photos et les avis récents.
 *
 * Jusqu'ici la note n'était qu'un CHIFFRE affiché — noter supposait d'avoir
 * payé, puis de passer par l'écran de notation. Le client qui appuyait sur les
 * étoiles n'obtenait rien. Ici, les étoiles se touchent : un appui ouvre la
 * saisie, le commentaire reste facultatif.
 *
 * Aucun compte requis : `submitRating` ouvre au besoin une session anonyme et
 * retombe sur l'avis invité. Aucune commande requise non plus — on note le
 * lieu, pas une visite précise.
 */
export default function RestaurantRating({
  rating,
  reviewCount,
}: {
  rating: number;
  reviewCount: number;
}) {
  const router = useRouter();
  const [stars, setStars] = useState(0);
  const [comment, setComment] = useState("");
  const [error, setError] = useState("");
  const [done, setDone] = useState(false);
  const [pending, start] = useTransition();

  const send = () => {
    if (stars < 1 || pending) return;
    setError("");
    start(async () => {
      const res = await submitRating(stars, 0, comment);
      if (res.error) {
        setError(res.error);
        return;
      }
      setDone(true);
      // La moyenne et la liste des avis viennent du serveur : on redemande la
      // page pour que le client voie son avis apparaître tout de suite.
      router.refresh();
    });
  };

  return (
    <div style={{ marginTop: 12 }}>
      {/* Résumé — la moyenne actuelle, comme avant. */}
      <div style={{ display: "inline-flex", alignItems: "center", gap: 8, background: "#fff", borderRadius: 999, padding: "8px 16px", boxShadow: "0 6px 16px rgba(0,0,0,.06)" }}>
        <Icon name="star" size={15} color={colors.star} />
        <span style={{ font: "700 14px var(--font)", color: colors.ink }}>
          {reviewCount > 0 ? rating.toFixed(1) : "Nouveau"}
        </span>
        <span style={{ font: "500 12px var(--font)", color: colors.inkMute }}>
          {reviewCount > 0 ? `· ${reviewCount} avis` : "· aucun avis pour l'instant"}
        </span>
      </div>

      {done ? (
        <div style={{ marginTop: 14, background: "#fff", borderRadius: 18, padding: "16px 18px", boxShadow: "0 6px 16px rgba(0,0,0,.06)" }}>
          <div style={{ font: "700 14px var(--font)", color: colors.ink }}>Merci pour votre avis 🙏</div>
          <div style={{ font: "400 12.5px/1.6 var(--font)", color: colors.inkMute, marginTop: 4 }}>
            Il rejoint les avis ci-dessous et compte dans la note du restaurant.
          </div>
        </div>
      ) : (
        <div style={{ marginTop: 14, background: "#fff", borderRadius: 18, padding: "16px 18px", boxShadow: "0 6px 16px rgba(0,0,0,.06)" }}>
          <div style={{ font: "600 13.5px var(--font)", color: colors.ink }}>Votre note</div>

          {/* Cibles de 40 px : sur un téléphone tenu d'une main, une étoile de
              20 px se rate une fois sur deux. */}
          <div style={{ display: "flex", justifyContent: "center", gap: 4, marginTop: 8 }}>
            {[1, 2, 3, 4, 5].map((n) => (
              <button
                key={n}
                type="button"
                onClick={() => setStars(n)}
                aria-label={`${n} étoile${n > 1 ? "s" : ""}`}
                aria-pressed={stars === n}
                style={{ width: 44, height: 44, border: "none", background: "transparent", cursor: "pointer", padding: 0, display: "flex", alignItems: "center", justifyContent: "center" }}
              >
                <svg width="30" height="30" viewBox="0 0 24 24" fill={n <= stars ? colors.star : "none"} stroke={n <= stars ? colors.star : "#D8D1CB"} strokeWidth="1.7" strokeLinejoin="round">
                  <path d="M12 3l2.7 5.6 6.1.8-4.5 4.3 1.1 6.1L12 16.9l-5.4 2.9 1.1-6.1L3.2 9.4l6.1-.8z" />
                </svg>
              </button>
            ))}
          </div>

          {/* Le commentaire n'apparaît qu'une fois la note choisie : tant qu'il
              n'y a rien à commenter, il n'encombre pas l'écran. */}
          {stars > 0 && (
            <>
              <textarea
                value={comment}
                onChange={(e) => setComment(e.target.value)}
                rows={3}
                maxLength={500}
                placeholder="Un mot sur votre visite ? (facultatif)"
                style={{ width: "100%", marginTop: 12, border: "1px solid #E9E4DF", borderRadius: 14, padding: "11px 13px", font: "400 13.5px/1.5 var(--font)", color: colors.ink, outline: "none", resize: "none", boxSizing: "border-box", background: "#FBFAF9" }}
              />
              <button
                type="button"
                onClick={send}
                disabled={pending}
                style={{ width: "100%", height: 48, marginTop: 10, borderRadius: 14, border: "none", cursor: pending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 14px var(--font)", opacity: pending ? 0.75 : 1 }}
              >
                {pending ? "Envoi…" : "Envoyer mon avis"}
              </button>
            </>
          )}

          {error && (
            <div role="alert" style={{ marginTop: 10, font: "500 12.5px/1.5 var(--font)", color: colors.danger, textAlign: "center" }}>
              {error}
            </div>
          )}
        </div>
      )}
    </div>
  );
}
