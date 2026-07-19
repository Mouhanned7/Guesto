"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, useTransition } from "react";
import type { Product, Review } from "@/lib/types";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { addToCart } from "@/lib/order-actions";
import Icon from "@/components/ui/Icon";
import FavoriteButton from "@/components/menu/FavoriteButton";
import QtyStepper from "@/components/ui/QtyStepper";
import HomeIndicator from "@/components/device/HomeIndicator";
import StatusBar from "@/components/device/StatusBar";
import { useToast } from "@/components/ui/Toast";

type Similar = { slug: string; name: string; kitchen: string; price: number; image: string };
type RestaurantInfo = { name: string; mode: string; table: string };

export default function ProductDetails({
  product,
  reviews,
  similar,
  restaurant,
  avatar,
  initialFavorite = false,
}: {
  product: Product;
  reviews: Review[];
  similar: Similar[];
  restaurant: RestaurantInfo;
  avatar: string;
  initialFavorite?: boolean;
}) {
  const router = useRouter();
  const toast = useToast();
  const [cartError, setCartError] = useState<string | null>(null);
  const [qty, setQty] = useState(1);
  const [adding, startAdding] = useTransition();
  const [descOpen, setDescOpen] = useState(false);

  // Ajout réel à la sélection de la table (Supabase) : on reste sur la page et
  // on affiche une notification avec un raccourci vers le panier.
  const handleAddToCart = () => {
    startAdding(async () => {
      const res = await addToCart(product.id, qty);
      if (res.error) setCartError(res.error);
      else
        toast(`${res.qty ?? qty}× ${product.name} dans le panier`, {
          href: "/panier",
          actionLabel: "Voir le panier",
        });
    });
  };

  // Visionneuse plein écran (photos + vidéo, swipe horizontal + miniatures).
  const [galleryOpen, setGalleryOpen] = useState(false);
  const [active, setActive] = useState(0);
  const trackRef = useRef<HTMLDivElement>(null);

  const media: { type: "image" | "video"; src: string }[] = [
    { type: "image", src: product.image },
    ...(product.gallery ?? [])
      .filter((g) => g !== product.image)
      .map((src) => ({ type: "image" as const, src })),
    ...(product.video ? [{ type: "video" as const, src: product.video }] : []),
  ];

  useEffect(() => {
    if (galleryOpen && trackRef.current)
      trackRef.current.scrollLeft = active * trackRef.current.clientWidth;
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [galleryOpen]);

  const goTo = (i: number) =>
    trackRef.current?.scrollTo({ left: i * trackRef.current.clientWidth, behavior: "smooth" });

  return (
    <div style={{ position: "absolute", inset: 0, background: "#fff", overflow: "hidden" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", overflowX: "hidden", paddingBottom: 108 }}>
        <div style={{ position: "absolute", top: 0, left: 0, right: 0, height: 170, background: "linear-gradient(180deg,#FCE6DC 0%,#ffffff 100%)" }} />

        {/* circular food peeking from the right — tap = plein écran */}
        <div
          onClick={() => { setActive(0); setGalleryOpen(true); }}
          role="button"
          aria-label="Voir les photos en plein écran"
          style={{ position: "absolute", right: -58, top: 104, width: 216, height: 216, borderRadius: "50%", overflow: "hidden", boxShadow: "0 16px 40px rgba(0,0,0,.15)", cursor: "pointer", zIndex: 2 }}
        >
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={product.image} alt={product.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>

        <div style={{ position: "relative" }}>
          <StatusBar time="10:40" />

          {/* top bar */}
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
            <button
              onClick={() => router.back()}
              style={{ width: 40, height: 40, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}
              aria-label="Retour"
            >
              <Icon name="chevronLeft" size={20} color="#222" strokeWidth={2.2} />
            </button>
            <span style={{ font: "600 20px var(--font)", color: colors.ink }}>Détails</span>
            <div style={{ width: 40, height: 40, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
            </div>
          </div>

          {/* info */}
          <div style={{ padding: "26px 24px 0", maxWidth: 215 }}>
            <h1 style={{ margin: 0, font: "700 24px/1.2 var(--font)", color: colors.ink }}>{product.name}</h1>
            <div style={{ display: "flex", alignItems: "center", gap: 5, marginTop: 10 }}>
              <Icon name="star" size={15} color={colors.star} />
              <span style={{ font: "600 13px var(--font)", color: "#222" }}>{product.rating.toFixed(1)}</span>
              <span style={{ font: "400 13px var(--font)", color: colors.inkMute }}>({product.reviewCount} avis)</span>
            </div>
            <div style={{ marginTop: 16, font: "400 13px var(--font)", color: colors.inkMute }}>Restaurant</div>
            <div style={{ font: "600 17px var(--font)", color: colors.ink, marginTop: 2 }}>{restaurant.name}</div>
            <div style={{ marginTop: 14, font: "400 13px var(--font)", color: colors.inkMute }}>Prix</div>
            <div style={{ font: "700 19px var(--font)", color: colors.brand, marginTop: 2 }}>{price(product.price)}</div>
          </div>

          {/* quantity */}
          <div style={{ padding: "18px 24px 0" }}>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Quantité</div>
            <QtyStepper initial={1} onChange={setQty} />
          </div>

          {/* Contenu détaillé sur une carte blanche, nettement sous la photo
              ronde (jamais par-dessus l'image). */}
          <div style={{ position: "relative", zIndex: 5, background: "#fff", marginTop: 34, borderTopLeftRadius: 28, borderTopRightRadius: 28, boxShadow: "0 -10px 26px rgba(23,19,28,.06)", paddingTop: 8 }}>
          {/* description */}
          <div style={{ padding: "18px 24px 0" }}>
            <div style={{ font: "600 16px var(--font)", color: colors.ink, marginBottom: 8 }}>Description</div>
            <p style={{ margin: 0, font: "400 13px/1.65 var(--font)", color: "#6f6f6f" }}>
              {descOpen || product.description.length <= 140
                ? product.description
                : `${product.description.slice(0, 140).trimEnd()}… `}
              {product.description.length > 140 && (
                <button
                  onClick={() => setDescOpen((o) => !o)}
                  style={{ color: colors.brand, font: "600 13px var(--font)", background: "none", padding: 0 }}
                >
                  {descOpen ? "Voir moins" : "Lire la suite"}
                </button>
              )}
            </p>
          </div>

          {/* ingredients */}
          <div style={{ padding: "22px 24px 0" }}>
            <div style={{ font: "600 16px var(--font)", color: colors.ink, marginBottom: 12 }}>Ingredients</div>
            <div style={{ display: "flex", flexWrap: "wrap", gap: 9 }}>
              {product.ingredients.map((ing) => (
                <span
                  key={ing}
                  style={{ display: "inline-flex", alignItems: "center", gap: 7, background: "#fff", boxShadow: "0 4px 12px rgba(0,0,0,.05)", borderRadius: 20, padding: "8px 14px", font: "500 13px var(--font)", color: "#444" }}
                >
                  <span style={{ width: 7, height: 7, borderRadius: "50%", background: colors.brand }} />
                  {ing}
                </span>
              ))}
            </div>
          </div>

          {/* reviews */}
          <div style={{ padding: "24px 24px 0" }}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 14 }}>
              <div style={{ font: "600 16px var(--font)", color: colors.ink }}>Avis clients</div>
              <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <Icon name="star" size={15} color={colors.star} />
                <span style={{ font: "700 14px var(--font)", color: colors.ink }}>{product.rating.toFixed(1)}</span>
                <span style={{ font: "500 12px var(--font)", color: colors.inkMute }}>· {product.reviewCount} avis</span>
              </div>
            </div>
            <div style={{ display: "flex", flexDirection: "column", gap: 11 }}>
              {reviews.map((r) => (
                <div key={r.id} style={{ background: "#fff", borderRadius: 18, padding: "13px 15px", boxShadow: "0 6px 16px rgba(0,0,0,.05)" }}>
                  <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img loading="lazy" decoding="async" src={r.avatar} alt={r.author} style={{ width: 34, height: 34, borderRadius: "50%", objectFit: "cover" }} />
                    <div style={{ flex: 1 }}>
                      <div style={{ font: "600 13px var(--font)", color: colors.ink }}>{r.author}</div>
                      <div style={{ font: "500 11px var(--font)", color: colors.inkMute }}>{r.date}</div>
                    </div>
                    <div style={{ font: "600 11px var(--font)", color: colors.star }}>
                      {"★".repeat(r.rating)}
                      {"☆".repeat(5 - r.rating)}
                    </div>
                  </div>
                  <div style={{ font: "400 12px/1.5 var(--font)", color: "#5d574f", marginTop: 8 }}>{r.text}</div>
                </div>
              ))}
            </div>
          </div>

          {/* similar — plats de la même catégorie, cliquables */}
          {similar.length > 0 && (
            <div style={{ padding: "18px 0 0 24px" }}>
              <div style={{ font: "600 16px var(--font)", color: colors.ink, marginBottom: 14 }}>Plats similaires</div>
              <div className="noscroll" style={{ display: "flex", gap: 14, overflowX: "auto", paddingRight: 24, paddingBottom: 4 }}>
                {similar.map((s) => (
                  <Link key={s.slug} href={`/produit/${s.slug}`} style={{ flex: "0 0 auto", width: 210, display: "flex", alignItems: "center", gap: 10, background: "#fff", borderRadius: 18, boxShadow: "0 6px 18px rgba(0,0,0,.08)", padding: 10 }}>
                    <div style={{ width: 52, height: 52, borderRadius: "50%", overflow: "hidden", flex: "none" }}>
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img loading="lazy" decoding="async" src={s.image} alt={s.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                    </div>
                    <div style={{ minWidth: 0 }}>
                      <div style={{ font: "600 13px var(--font)", color: colors.ink, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{s.name}</div>
                      <div style={{ font: "400 11px var(--font)", color: colors.inkMute, margin: "2px 0 4px" }}>{s.kitchen}</div>
                      <div style={{ font: "700 13px var(--font)", color: colors.brand }}>{price(s.price)}</div>
                    </div>
                  </Link>
                ))}
              </div>
            </div>
          )}
          </div>
          {/* fin carte blanche détaillée */}
        </div>
      </div>

      {/* bottom CTAs */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 26px", background: "#fff", display: "flex", alignItems: "center", gap: 12 }}>
        <FavoriteButton
          productId={product.id}
          initialFavorite={initialFavorite}
          variant="cta"
          onError={setCartError}
        />
        <button
          onClick={handleAddToCart}
          disabled={adding}
          style={{ flex: 1, height: 58, borderRadius: 30, border: `1.5px solid ${colors.brand}`, background: colors.brand, color: "#fff", font: "600 15px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", gap: 7, opacity: adding ? 0.6 : 1 }}
        >
          <Icon name="cart" size={19} color="#fff" strokeWidth={1.8} />
          {adding ? "Ajout…" : "Ajouter au panier"}
        </button>
      </div>

      {cartError && (
        <div
          role="alert"
          onClick={() => setCartError(null)}
          style={{ position: "absolute", left: 20, right: 20, bottom: 104, zIndex: 55, background: "#FDECEC", color: "#D64545", borderRadius: 14, padding: "12px 16px", font: "500 13px var(--font)", boxShadow: "0 8px 20px rgba(0,0,0,.15)" }}
        >
          {cartError}
        </div>
      )}

      {/* fullscreen media gallery */}
      {galleryOpen && (
        <div style={{ position: "absolute", inset: 0, zIndex: 60, background: "rgba(12,9,7,.97)", display: "flex", flexDirection: "column" }}>
          {/* header : compteur + fermer */}
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", padding: "18px 20px 10px", flex: "none" }}>
            <span style={{ font: "600 14px var(--font)", color: "#fff" }}>
              {active + 1} / {media.length}
            </span>
            <button
              onClick={() => setGalleryOpen(false)}
              aria-label="Fermer"
              style={{ width: 38, height: 38, borderRadius: "50%", background: "rgba(255,255,255,.14)", color: "#fff", font: "600 16px var(--font)", lineHeight: 0 }}
            >
              ✕
            </button>
          </div>

          {/* piste swipeable (scroll-snap) */}
          <div
            ref={trackRef}
            className="noscroll"
            onScroll={(e) =>
              setActive(Math.round(e.currentTarget.scrollLeft / e.currentTarget.clientWidth))
            }
            style={{ flex: 1, display: "flex", overflowX: "auto", overflowY: "hidden", scrollSnapType: "x mandatory" }}
          >
            {media.map((m, i) => (
              <div
                key={i}
                style={{ flex: "none", width: "100%", height: "100%", scrollSnapAlign: "center", display: "flex", alignItems: "center", justifyContent: "center", padding: 14 }}
              >
                {m.type === "image" ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img src={m.src} alt={`${product.name} ${i + 1}`} style={{ maxWidth: "100%", maxHeight: "100%", objectFit: "contain", borderRadius: 18 }} />
                ) : (
                  <video src={m.src} controls playsInline style={{ maxWidth: "100%", maxHeight: "100%", borderRadius: 18 }} />
                )}
              </div>
            ))}
          </div>

          {/* bande de miniatures photos / vidéos */}
          <div className="noscroll" style={{ display: "flex", gap: 10, padding: "14px 20px 28px", overflowX: "auto", flex: "none" }}>
            {media.map((m, i) => (
              <button
                key={i}
                onClick={() => goTo(i)}
                aria-label={`Média ${i + 1}`}
                style={{
                  width: 56,
                  height: 56,
                  borderRadius: 12,
                  overflow: "hidden",
                  flex: "none",
                  padding: 0,
                  position: "relative",
                  background: "#000",
                  border: i === active ? `2.5px solid ${colors.brand}` : "2.5px solid rgba(255,255,255,.18)",
                  opacity: i === active ? 1 : 0.55,
                }}
              >
                {m.type === "image" ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img loading="lazy" decoding="async" src={m.src} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                ) : (
                  <>
                    <video src={m.src} muted style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                    <span style={{ position: "absolute", inset: 0, display: "flex", alignItems: "center", justifyContent: "center", color: "#fff", font: "700 15px var(--font)", background: "rgba(0,0,0,.25)" }}>
                      ▶
                    </span>
                  </>
                )}
              </button>
            ))}
          </div>
        </div>
      )}

      <HomeIndicator color="#1a1a1a" />
    </div>
  );
}
