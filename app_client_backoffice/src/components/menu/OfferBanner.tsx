"use client";

import { useState } from "react";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";

/**
 * Encart « À la une » : une offre dynamique gérée depuis le back-office (les
 * produits portant un badge promo). Peut regrouper plusieurs plats.
 * Au clic → pop-up : un invité doit créer un compte pour profiter de l'offre ;
 * un client connecté est envoyé vers la page /offres.
 */
type OfferItem = { slug: string; name: string; price: number; image: string; badge?: string };

/**
 * Ombre des boutons de la pop-up : halo BLANC, plus une ombre neutre discrète
 * pour conserver le relief. L'ancien halo orange du thème tirait sur le rouge
 * et donnait un air d'alerte à ce qui est une offre.
 */
const OFFER_CTA_SHADOW = "0 0 0 4px rgba(255,255,255,.9), 0 10px 24px rgba(23,19,28,.14)";

export default function OfferBanner({
  offers,
  isGuest,
}: {
  offers: OfferItem[];
  isGuest: boolean;
}) {
  const [open, setOpen] = useState(false);
  const first = offers[0];
  if (!first) return null;

  const many = offers.length > 1;
  const title = many ? `${offers.length} offres à saisir` : first.name;

  return (
    <>
      <div style={{ margin: "14px 24px 0" }}>
        <button
          type="button"
          onClick={() => setOpen(true)}
          style={{
            width: "100%",
            textAlign: "left",
            height: 138,
            // Dégradé primaire → secondaire du thème du restaurant.
            background: `linear-gradient(135deg, ${colors.brand} 0%, ${colors.brand2} 100%)`,
            borderRadius: 24,
            position: "relative",
            overflow: "hidden",
            display: "flex",
            alignItems: "center",
            animation: "offerFloat 3.6s ease-in-out infinite",
            willChange: "transform",
          }}
        >
          <div style={{ paddingLeft: 24, paddingRight: 148, color: "#fff", zIndex: 1, minWidth: 0 }}>
            {/* Le badge est saisi librement au back-office : « -30% » comme
                « Notre spécialité maison ». Sur une seule ligne en 26 px, tout
                ce qui dépasse 12 caractères était coupé. On réduit la taille et
                on autorise une seconde ligne au lieu de tronquer. */}
            <div
              style={{
                font: `800 ${(first.badge ?? "").length > 12 ? 19 : 26}px/1.15 var(--font)`,
                display: "-webkit-box",
                WebkitLineClamp: 2,
                WebkitBoxOrient: "vertical",
                overflow: "hidden",
              }}
            >
              {first.badge}
            </div>
            <div style={{ font: "600 14px/1.25 var(--font)", marginTop: 5 }}>{title}</div>
            <span
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: 5,
                marginTop: 10,
                padding: "5px 11px",
                borderRadius: 20,
                background: "rgba(255,255,255,.22)",
                font: "700 11px var(--font)",
                color: "#fff",
              }}
            >
              En profiter ›
            </span>
          </div>
          <div
            style={{
              position: "absolute",
              right: 18,
              top: "50%",
              transform: "translateY(-50%)",
              width: 118,
              height: 118,
              borderRadius: "50%",
              overflow: "hidden",
              boxShadow: "0 8px 20px rgba(0,0,0,.2)",
              animation: "offerPulse 3s ease-in-out infinite",
            }}
          >
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img loading="lazy" decoding="async" src={first.image} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          </div>
          <div style={{ position: "absolute", left: -30, bottom: -40, width: 160, height: 160, borderRadius: "50%", background: "rgba(255,255,255,.08)" }} />
          <div
            style={{
              position: "absolute",
              top: 0,
              bottom: 0,
              left: "-60%",
              width: "34%",
              background: "linear-gradient(110deg, transparent, rgba(255,255,255,.30), transparent)",
              transform: "skewX(-18deg)",
              animation: "offerShine 3.4s ease-in-out infinite",
              pointerEvents: "none",
            }}
          />
        </button>
      </div>

      {open && <OfferModal offers={offers} isGuest={isGuest} onClose={() => setOpen(false)} />}
    </>
  );
}

function OfferModal({
  offers,
  isGuest,
  onClose,
}: {
  offers: OfferItem[];
  isGuest: boolean;
  onClose: () => void;
}) {
  const first = offers[0];
  const many = offers.length > 1;

  return (
    <div
      role="dialog"
      aria-modal="true"
      onClick={onClose}
      style={{
        position: "fixed",
        inset: 0,
        zIndex: 95,
        background: "rgba(20,15,12,.5)",
        backdropFilter: "blur(3px)",
        display: "flex",
        alignItems: "flex-end",
        animation: "offerBackdropIn .2s ease both",
      }}
    >
      <div
        onClick={(e) => e.stopPropagation()}
        style={{
          width: "100%",
          background: "#fff",
          borderRadius: "26px 26px 0 0",
          padding: "22px 24px calc(26px + env(safe-area-inset-bottom, 0px))",
          boxShadow: "0 -20px 50px rgba(23,19,28,.22)",
          animation: "offerSheetIn .3s cubic-bezier(.4,0,.2,1) both",
        }}
      >
        <div style={{ width: 42, height: 5, borderRadius: 3, background: "#E7E2DE", margin: "0 auto 18px" }} />

        <div
          style={{
            width: 56,
            height: 56,
            borderRadius: 17,
            background: colors.peachB,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            marginBottom: 16,
          }}
        >
          <span style={{ fontSize: 28 }}>🎁</span>
        </div>

        <div style={{ font: "800 21px var(--font)", color: colors.ink }}>
          {isGuest ? "Débloquez cette offre" : many ? "Nos offres du moment" : "Offre du moment"}
        </div>
        <div style={{ font: "400 14px/1.55 var(--font)", color: colors.inkMute, marginTop: 8 }}>
          {isGuest ? (
            <>
              Créez un compte gratuit pour profiter de{" "}
              <b style={{ color: colors.brand }}>{first.badge}</b>
              {many ? ` sur ${offers.length} plats` : ` sur ${first.name}`}. Points de fidélité : coming soon.
            </>
          ) : (
            <>
              {many ? `${offers.length} plats sont` : `${first.name} est`} en promotion rien que pour vous —
              profitez-en avant la fin.
            </>
          )}
        </div>

        {/* aperçu des plats de l'offre */}
        <div className="noscroll" style={{ display: "flex", gap: 10, overflowX: "auto", margin: "18px 0 4px" }}>
          {offers.slice(0, 6).map((o) => (
            <div key={o.slug} style={{ flex: "none", width: 96 }}>
              <div style={{ width: 96, height: 72, borderRadius: 14, overflow: "hidden", position: "relative" }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img loading="lazy" decoding="async" src={o.image} alt={o.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                {/* Pastille posée sur une vignette de 96 px : un badge long
                    la faisait déborder hors de la photo. */}
                <span style={{ position: "absolute", top: 6, left: 6, maxWidth: 84, padding: "2px 7px", borderRadius: 8, background: colors.brand, color: "#fff", font: "700 9px var(--font)", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                  {o.badge}
                </span>
              </div>
              <div style={{ font: "600 11px var(--font)", color: colors.ink, marginTop: 5, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{o.name}</div>
              <div style={{ font: "700 11px var(--font)", color: colors.brand }}>{price(o.price)}</div>
            </div>
          ))}
        </div>

        <div style={{ marginTop: 18, display: "flex", flexDirection: "column", gap: 10 }}>
          {isGuest ? (
            <>
              <Link
                href="/inscription"
                style={{ height: 54, borderRadius: 27, background: colors.brand, color: "#fff", font: "700 15px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: OFFER_CTA_SHADOW }}
              >
                Créer un compte
              </Link>
              <Link
                href="/connexion"
                style={{ height: 52, borderRadius: 26, border: `1.5px solid ${colors.brand}`, color: colors.brand, font: "600 14px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}
              >
                J&apos;ai déjà un compte
              </Link>
            </>
          ) : (
            <Link
              href="/offres"
              style={{ height: 54, borderRadius: 27, background: colors.brand, color: "#fff", font: "700 15px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: OFFER_CTA_SHADOW }}
            >
              Voir les offres
            </Link>
          )}
          <button
            type="button"
            onClick={onClose}
            style={{ height: 44, background: "none", color: colors.inkMute, font: "600 13px var(--font)" }}
          >
            Plus tard
          </button>
        </div>
      </div>
    </div>
  );
}
