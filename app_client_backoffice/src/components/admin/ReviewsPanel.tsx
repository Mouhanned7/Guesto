"use client";

import { useMemo, useState } from "react";
import { colors } from "@/lib/theme";
import type { AdminReview, AdminReviews, ReviewKind } from "@/data/admin";

const card: React.CSSProperties = {
  background: "#fff",
  borderRadius: 18,
  boxShadow: "0 8px 24px rgba(23,19,28,.05)",
};

type Tab = ReviewKind | "all";

const TABS: { key: Tab; label: string }[] = [
  { key: "all", label: "Tous" },
  { key: "restaurant", label: "Restaurant" },
  { key: "service", label: "Service" },
  { key: "produit", label: "Produits" },
];

const KIND_STYLE: Record<ReviewKind, { bg: string; fg: string; label: string }> = {
  restaurant: { bg: "#FCEAE2", fg: "#C4562B", label: "Restaurant" },
  service: { bg: "#EAF2FD", fg: "#2A6FDB", label: "Service" },
  produit: { bg: "#F3EDFA", fg: "#8A4FBE", label: "Produit" },
};

/** Étoiles pleines/vides — arrondi au demi-point près via l'entier le plus proche. */
function Stars({ value, size = 13 }: { value: number; size?: number }) {
  const filled = Math.round(value);
  return (
    <span style={{ display: "inline-flex", gap: 1 }} aria-label={`${value.toFixed(1)} sur 5`}>
      {Array.from({ length: 5 }).map((_, i) => (
        <svg key={i} width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
          <path
            d="M12 2l3 6.5 7 .9-5.1 4.9 1.3 7L12 18l-6.2 3.3 1.3-7L2 9.4l7-.9z"
            fill={i < filled ? colors.star : "#E7E2DE"}
          />
        </svg>
      ))}
    </span>
  );
}

/**
 * Tous les avis reçus par le restaurant, réunis en un seul endroit :
 * note du restaurant, note du service (serveur) et notes des plats.
 *
 * Ces trois familles vivent dans deux tables distinctes et n'étaient visibles
 * nulle part côté propriétaire — seule la moyenne globale apparaissait en KPI.
 * Un avis compte surtout par son COMMENTAIRE : le filtre « Avec commentaire »
 * isole ceux sur lesquels il y a réellement quelque chose à faire.
 */
export default function ReviewsPanel({ data }: { data: AdminReviews }) {
  const [tab, setTab] = useState<Tab>("all");
  const [onlyComments, setOnlyComments] = useState(false);
  const [limit, setLimit] = useState(8);

  const filtered = useMemo(() => {
    let list = tab === "all" ? data.reviews : data.reviews.filter((r) => r.kind === tab);
    if (onlyComments) list = list.filter((r) => r.comment !== "");
    return list;
  }, [data.reviews, tab, onlyComments]);

  const shown = filtered.slice(0, limit);
  const commented = data.reviews.filter((r) => r.comment !== "").length;

  return (
    <div style={{ ...card, padding: 22, marginTop: 20 }}>
      <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", gap: 12, flexWrap: "wrap" }}>
        <div>
          <span style={{ font: "700 16px var(--font)", color: "#1A1520" }}>Avis clients</span>
          <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {data.stats.all.count} avis · {commented} avec commentaire
          </div>
        </div>
        {data.stats.all.count > 0 && (
          <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
            <Stars value={data.stats.all.avg} size={15} />
            <span style={{ font: "800 17px var(--font)", color: "#1A1520" }}>
              {data.stats.all.avg.toFixed(1)}
            </span>
          </div>
        )}
      </div>

      {data.stats.all.count === 0 ? (
        <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 18 }}>
          Aucun avis pour le moment. Ils arrivent après le paiement, quand le client note sa visite.
        </div>
      ) : (
        <>
          {/* Moyenne par famille : un 4,8 global peut masquer un service à 3,2. */}
          <div style={{ display: "flex", gap: 10, marginTop: 16, flexWrap: "wrap" }}>
            {(["restaurant", "service", "produit"] as const).map((k) => (
              <div
                key={k}
                style={{ flex: "1 1 140px", padding: "12px 14px", borderRadius: 13, background: KIND_STYLE[k].bg }}
              >
                <div style={{ font: "600 11px var(--font)", color: KIND_STYLE[k].fg }}>{KIND_STYLE[k].label}</div>
                <div style={{ display: "flex", alignItems: "baseline", gap: 6, marginTop: 3 }}>
                  <span style={{ font: "800 19px var(--font)", color: "#1A1520" }}>
                    {data.stats[k].count ? data.stats[k].avg.toFixed(1) : "—"}
                  </span>
                  <span style={{ font: "500 11px var(--font)", color: "#9A9299" }}>
                    {data.stats[k].count} avis
                  </span>
                </div>
              </div>
            ))}
          </div>

          {/* filtres */}
          <div style={{ display: "flex", gap: 8, marginTop: 18, flexWrap: "wrap", alignItems: "center" }}>
            {TABS.map((t) => {
              const active = t.key === tab;
              const count = t.key === "all" ? data.stats.all.count : data.stats[t.key].count;
              return (
                <button
                  key={t.key}
                  type="button"
                  onClick={() => {
                    setTab(t.key);
                    setLimit(8);
                  }}
                  style={{
                    padding: "7px 13px",
                    borderRadius: 11,
                    border: "1px solid " + (active ? colors.brand : "#E4DFDA"),
                    cursor: "pointer",
                    background: active ? colors.brand : "#fff",
                    color: active ? "#fff" : "#5C5560",
                    font: "600 12px var(--font)",
                  }}
                >
                  {t.label} · {count}
                </button>
              );
            })}
            <button
              type="button"
              onClick={() => {
                setOnlyComments((v) => !v);
                setLimit(8);
              }}
              style={{
                marginLeft: "auto",
                padding: "7px 13px",
                borderRadius: 11,
                border: "1px solid " + (onlyComments ? "#1F9D5B" : "#E4DFDA"),
                cursor: "pointer",
                background: onlyComments ? "#E9F7EF" : "#fff",
                color: onlyComments ? "#1F9D5B" : "#5C5560",
                font: "600 12px var(--font)",
              }}
            >
              {onlyComments ? "✓ " : ""}Avec commentaire
            </button>
          </div>

          {/* liste */}
          <div style={{ marginTop: 14, display: "flex", flexDirection: "column", gap: 10 }}>
            {shown.length === 0 && (
              <div style={{ font: "500 13px var(--font)", color: "#9A9299", padding: "18px 0" }}>
                Aucun avis dans ce filtre.
              </div>
            )}
            {shown.map((r) => (
              <ReviewRow key={r.id} review={r} />
            ))}
          </div>

          {filtered.length > shown.length && (
            <button
              type="button"
              onClick={() => setLimit((n) => n + 25)}
              style={{
                width: "100%",
                height: 42,
                marginTop: 12,
                borderRadius: 12,
                border: `1px solid ${colors.brand}`,
                cursor: "pointer",
                background: "#fff",
                color: colors.brand,
                font: "700 13px var(--font)",
              }}
            >
              Voir plus ({filtered.length - shown.length} restants)
            </button>
          )}
        </>
      )}
    </div>
  );
}

function ReviewRow({ review: r }: { review: AdminReview }) {
  const style = KIND_STYLE[r.kind];
  // Une note basse est le signal à ne pas manquer dans une liste longue.
  const low = r.rating > 0 && r.rating <= 2;

  return (
    <div
      style={{
        padding: 14,
        borderRadius: 14,
        background: low ? "#FDF3F2" : "#FAF8F6",
        border: low ? "1px solid #F3D9D6" : "1px solid transparent",
      }}
    >
      <div style={{ display: "flex", alignItems: "center", gap: 10, flexWrap: "wrap" }}>
        <span
          style={{
            padding: "3px 9px",
            borderRadius: 8,
            background: style.bg,
            color: style.fg,
            font: "700 10px var(--font)",
            flex: "none",
          }}
        >
          {style.label}
        </span>
        {r.subject && (
          <span style={{ font: "600 13px var(--font)", color: "#1A1520", minWidth: 0, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
            {r.subject}
          </span>
        )}
        <span style={{ marginLeft: "auto", display: "flex", alignItems: "center", gap: 7, flex: "none" }}>
          <Stars value={r.rating} />
          <span style={{ font: "700 12px var(--font)", color: low ? "#C0453F" : "#1A1520" }}>
            {r.rating.toFixed(1)}
          </span>
        </span>
      </div>

      {r.comment && (
        <div style={{ font: "400 13px/1.55 var(--font)", color: "#5C5560", marginTop: 8 }}>
          « {r.comment} »
        </div>
      )}

      <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 8 }}>
        {r.author} · {r.date} ({r.ago})
      </div>
    </div>
  );
}
