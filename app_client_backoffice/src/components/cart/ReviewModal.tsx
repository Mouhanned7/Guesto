"use client";

import { useState, useTransition } from "react";
import { colors } from "@/lib/theme";
import StarRow from "@/components/ui/StarRow";
import SocialLinks from "@/components/ui/SocialLinks";
import { submitVisitReview } from "@/lib/rating-actions";

type ProductLine = { slug: string; name: string; image: string };
type RowState = { stars: number; comment: string; open: boolean };

// Étoiles VIDES par défaut : chaque note doit être un choix explicite.
const initRow = (): RowState => ({ stars: 0, comment: "", open: false });

/**
 * Avis de visite en pop-up (dans la page paiement). On note le restaurant, le
 * service et chaque plat ; taper une ligne ouvre son champ commentaire.
 * À l'envoi → callback onDone(points) : le parent redirige vers le menu.
 */
export default function ReviewModal({
  products,
  orderId,
  onClose,
  onDone,
  googleMapsUrl = null,
  instagramUrl = null,
  facebookUrl = null,
}: {
  products: ProductLine[];
  orderId: string | null;
  onClose: () => void;
  onDone: (points: number) => void;
  /** Liens publics du restaurant — affichés AVANT la notation. */
  googleMapsUrl?: string | null;
  instagramUrl?: string | null;
  facebookUrl?: string | null;
}) {
  const [restaurant, setRestaurant] = useState<RowState>(initRow());
  const [service, setService] = useState<RowState>(initRow());
  const [ambiance, setAmbiance] = useState<RowState>(initRow());
  const [dishes, setDishes] = useState<RowState[]>(products.map(initRow));
  const [error, setError] = useState<string | null>(null);
  const [saving, start] = useTransition();

  const setDish = (i: number, patch: Partial<RowState>) =>
    setDishes((rs) => rs.map((r, idx) => (idx === i ? { ...r, ...patch } : r)));

  const submit = () => {
    setError(null);
    if (restaurant.stars < 1 || service.stars < 1) {
      setError("Choisissez vos étoiles (restaurant et service) avant d'envoyer.");
      return;
    }
    start(async () => {
      const res = await submitVisitReview({
        restaurant: { stars: restaurant.stars, comment: restaurant.comment },
        service: { stars: service.stars, comment: service.comment },
        ambiance: { stars: ambiance.stars, comment: ambiance.comment },
        products: products.map((p, i) => ({
          slug: p.slug,
          name: p.name,
          stars: dishes[i].stars,
          comment: dishes[i].comment,
        })),
        orderId,
      });
      if (res.error) setError(res.error);
      else onDone(res.points ?? 0);
    });
  };

  const commentBox = (value: string, onChange: (v: string) => void, placeholder: string) => (
    <textarea
      value={value}
      onChange={(e) => onChange(e.target.value)}
      placeholder={placeholder}
      style={{ width: "100%", marginTop: 10, background: "#F6F5F4", borderRadius: 12, padding: "10px 12px", font: "400 13px var(--font)", color: colors.ink, minHeight: 58, border: "none", outline: "none", resize: "none" }}
    />
  );

  return (
    <div
      role="dialog"
      aria-modal="true"
      onClick={onClose}
      style={{ position: "fixed", inset: 0, zIndex: 96, background: "rgba(20,15,12,.5)", backdropFilter: "blur(3px)", display: "flex", alignItems: "flex-end", animation: "offerBackdropIn .2s ease both" }}
    >
      <div
        onClick={(e) => e.stopPropagation()}
        style={{ width: "100%", maxHeight: "88%", display: "flex", flexDirection: "column", background: "#fff", borderRadius: "26px 26px 0 0", boxShadow: "0 -20px 50px rgba(23,19,28,.22)", animation: "offerSheetIn .3s cubic-bezier(.4,0,.2,1) both" }}
      >
        <div style={{ padding: "18px 24px 6px", flex: "none" }}>
          <div style={{ width: 42, height: 5, borderRadius: 3, background: "#E7E2DE", margin: "0 auto 16px" }} />
          <div style={{ font: "800 20px var(--font)", color: colors.ink }}>Noter ma visite</div>
          <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>
            Touchez une ligne pour ajouter un commentaire.
          </div>
        </div>

        <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "8px 24px 4px" }}>
          {/* Liens publics AVANT la notation : c'est le moment où le client
              est le plus disposé à laisser un avis Google / suivre le resto. */}
          {(googleMapsUrl || instagramUrl || facebookUrl) && (
            <div style={{ marginBottom: 14 }}>
              <SocialLinks
                googleMapsUrl={googleMapsUrl}
                instagramUrl={instagramUrl}
                facebookUrl={facebookUrl}
              />
            </div>
          )}

          {/* restaurant */}
          <RateBlock
            label="Restaurant"
            row={restaurant}
            onStars={(v) => setRestaurant((r) => ({ ...r, stars: v }))}
            onToggle={() => setRestaurant((r) => ({ ...r, open: !r.open }))}
          >
            {restaurant.open && commentBox(restaurant.comment, (v) => setRestaurant((r) => ({ ...r, comment: v })), "Votre avis sur le restaurant…")}
          </RateBlock>

          {/* service */}
          <RateBlock
            label="Service"
            row={service}
            onStars={(v) => setService((r) => ({ ...r, stars: v }))}
            onToggle={() => setService((r) => ({ ...r, open: !r.open }))}
          >
            {service.open && commentBox(service.comment, (v) => setService((r) => ({ ...r, comment: v })), "Votre avis sur le service…")}
          </RateBlock>

          <RateBlock
            label="Ambiance"
            row={ambiance}
            onStars={(v) => setAmbiance((r) => ({ ...r, stars: v }))}
            onToggle={() => setAmbiance((r) => ({ ...r, open: !r.open }))}
          >
            {ambiance.open && commentBox(ambiance.comment, (v) => setAmbiance((r) => ({ ...r, comment: v })), "Votre avis sur l'ambiance…")}
          </RateBlock>

          {products.length > 0 && (
            <div style={{ font: "700 15px var(--font)", color: colors.ink, margin: "14px 0 10px" }}>Vos plats</div>
          )}
          {products.map((p, i) => (
            <RateBlock
              key={p.slug}
              label={p.name}
              image={p.image}
              row={dishes[i]}
              onStars={(v) => setDish(i, { stars: v })}
              onToggle={() => setDish(i, { open: !dishes[i].open })}
            >
              {dishes[i].open && commentBox(dishes[i].comment, (v) => setDish(i, { comment: v }), `Votre avis sur ${p.name}…`)}
            </RateBlock>
          ))}

          {error && (
            <div style={{ marginTop: 12, padding: "11px 14px", borderRadius: 12, background: "#FDECEC", font: "500 13px var(--font)", color: colors.danger }}>
              {error}
            </div>
          )}
        </div>

        <div style={{ padding: "12px 24px calc(24px + env(safe-area-inset-bottom, 0px))", flex: "none" }}>
          <button
            type="button"
            onClick={submit}
            disabled={saving || restaurant.stars === 0 || service.stars === 0}
            style={{ width: "100%", height: 56, borderRadius: 28, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)", opacity: saving || restaurant.stars === 0 || service.stars === 0 ? 0.55 : 1 }}
          >
            {saving ? "Envoi…" : restaurant.stars === 0 || service.stars === 0 ? "Choisissez vos étoiles" : "Envoyer mon avis"}
          </button>
        </div>
      </div>
    </div>
  );
}

function RateBlock({
  label,
  image,
  row,
  onStars,
  onToggle,
  children,
}: {
  label: string;
  image?: string;
  row: RowState;
  onStars: (v: number) => void;
  onToggle: () => void;
  children?: React.ReactNode;
}) {
  return (
    <div style={{ background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "13px 15px", marginBottom: 12 }}>
      <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
        {image && (
          <div style={{ width: 42, height: 42, borderRadius: 11, overflow: "hidden", flex: "none" }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img loading="lazy" decoding="async" src={image} alt={label} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          </div>
        )}
        <button type="button" onClick={onToggle} style={{ flex: 1, textAlign: "left", background: "none", font: "600 14px var(--font)", color: colors.ink, display: "flex", alignItems: "center", gap: 6 }}>
          {label}
          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke={colors.inkMute} strokeWidth="2" strokeLinecap="round">
            <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z" />
          </svg>
        </button>
        <StarRow value={row.stars} onChange={onStars} size={18} gap={3} />
      </div>
      {children}
    </div>
  );
}
