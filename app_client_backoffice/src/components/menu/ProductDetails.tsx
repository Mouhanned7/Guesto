"use client";

import Link from "next/link";
import { useEffect, useRef, useState, useTransition } from "react";
import { useGoBack } from "@/lib/go-back";
import type { Product, Review } from "@/lib/types";
import { colors } from "@/lib/theme";
import { useMenuOnly } from "@/lib/menu-only";
import CartFab from "@/components/navigation/CartFab";
import { price } from "@/lib/format";
import { addToCart } from "@/lib/order-actions";
import Icon from "@/components/ui/Icon";
import FavoriteButton from "@/components/menu/FavoriteButton";
import AddToCartButton from "@/components/menu/AddToCartButton";
import QtyStepper from "@/components/ui/QtyStepper";
import HomeIndicator from "@/components/device/HomeIndicator";
import { useToast } from "@/components/ui/Toast";
import { thumb } from "@/data/images";

type Similar = { id: string; slug: string; name: string; kitchen: string; price: number; image: string };

export default function ProductDetails({
  product,
  reviews,
  similar,
  initialFavorite = false,
}: {
  // `videos` : liste complète des vidéos (fournie par getProduct). Le type
  // partagé `Product` ne porte qu'une vidéo, on l'étend ici pour l'afficher.
  product: Product & { videos?: string[] };
  reviews: Review[];
  similar: Similar[];
  initialFavorite?: boolean;
}) {
  const goBack = useGoBack();
  const toast = useToast();
  const [cartError, setCartError] = useState<string | null>(null);
  const [qty, setQty] = useState(1);
  // CARTE SEULE (fast-food) : on commande au comptoir. La fiche reste — photo,
  // description, ingrédients, allergènes : c'est même tout son intérêt ici —
  // mais elle ne propose plus rien à ajouter.
  const menuOnly = useMenuOnly();
  // Type choisi (parfum…) pour un produit à déclinaisons. Pas de présélection :
  // « Milkshake aux choix » sans choix explicite, c'est le serveur qui repasse
  // à la table demander lequel — exactement ce qu'on veut éviter.
  const [variant, setVariant] = useState<string | null>(null);
  const variants = product.variants ?? [];
  const needsVariant = variants.length > 0 && !variant;
  // Suppléments choisis, avec leur NOMBRE : « double Nutella » est une demande
  // courante, et le simple oui/non obligeait le convive à commander deux
  // crêpes ou à le dire au serveur. Seuls les NOMS partent au serveur (répétés
  // autant de fois que demandé) : le prix est relu en base par addToCart —
  // jamais celui affiché.
  const [supps, setSupps] = useState<Record<string, number>>({});
  const supplements = product.supplements ?? [];
  /** Nombre total d'unités choisies, toutes lignes confondues. */
  const suppsCount = supplements.reduce((n, o) => n + (supps[o.name] ?? 0), 0);
  const suppsTotal = supplements.reduce((sum, o) => sum + (o.price || 0) * (supps[o.name] ?? 0), 0);

  /** Un même supplément ne se prend pas dix fois : au-delà, c'est une erreur
   *  de manipulation, pas une commande. */
  const SUPP_MAX = 9;
  const changeSupp = (nom: string, delta: number) =>
    setSupps((prev) => {
      const suivant = Math.min(SUPP_MAX, Math.max(0, (prev[nom] ?? 0) + delta));
      const copie = { ...prev };
      if (suivant === 0) delete copie[nom];
      else copie[nom] = suivant;
      return copie;
    });

  /** Ce qui part au serveur : un nom par unité demandée. */
  const suppsPourLeServeur = supplements.flatMap((o) =>
    Array.from({ length: supps[o.name] ?? 0 }, () => o.name),
  );
  const [adding, startAdding] = useTransition();
  const [descOpen, setDescOpen] = useState(false);
  // Les avis sont sous les « plats similaires » : les dérouler tous par défaut
  // repousserait ces suggestions hors de portée du pouce.
  const [allReviews, setAllReviews] = useState(false);

  // Ajout réel à la sélection de la table (Supabase) : on reste sur la page et
  // on affiche une notification avec un raccourci vers le panier.
  const handleAddToCart = () => {
    if (needsVariant) {
      // Le bouton est visuellement inactif, mais on explique aussi POURQUOI.
      setCartError("Choisissez d'abord votre type ci-dessous.");
      return;
    }
    setCartError(null);
    startAdding(async () => {
      const res = await addToCart(
        product.id,
        qty,
        variant ?? undefined,
        suppsPourLeServeur.length ? suppsPourLeServeur : undefined,
      );
      if (res.error) setCartError(res.error);
      else if (res.pendingValidation)
        // Commande déjà confirmée : l'ajout doit être validé par le serveur.
        toast(`${product.name} envoyé au serveur pour validation`, {
          href: "/panier",
          actionLabel: "Voir le panier",
        });
      else
        toast(`${res.qty ?? qty}× ${product.name}${variant ? ` (${variant})` : ""} dans le panier`, {
          href: "/panier",
          actionLabel: "Voir le panier",
        });
    });
  };

  // Visionneuse plein écran (photos + vidéo, swipe horizontal + miniatures).
  const [galleryOpen, setGalleryOpen] = useState(false);
  const [active, setActive] = useState(0);
  const trackRef = useRef<HTMLDivElement>(null);

  // Toutes les vidéos : `videos` (multi) si présent, sinon la vidéo unique legacy.
  const videos = (
    product.videos && product.videos.length
      ? product.videos
      : product.video
        ? [product.video]
        : []
  ).filter(Boolean);

  // LES VIDÉOS D'ABORD, puis les photos : une vidéo de plat vend mieux qu'une
  // photo, on l'ouvre donc en premier dans la visionneuse.
  const media: { type: "image" | "video"; src: string }[] = [
    ...videos.map((src) => ({ type: "video" as const, src })),
    { type: "image" as const, src: product.image },
    ...(product.gallery ?? [])
      .filter((g) => g !== product.image)
      .map((src) => ({ type: "image" as const, src })),
  ];

  useEffect(() => {
    if (galleryOpen && trackRef.current)
      trackRef.current.scrollLeft = active * trackRef.current.clientWidth;
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [galleryOpen]);

  // Une seule vidéo joue à la fois : celle affichée. Elle démarre toute seule
  // (la visionneuse s'ouvre sur un tap, donc le geste utilisateur requis par
  // les navigateurs est déjà acquis) et se met en pause dès qu'on glisse vers
  // une photo — sinon le son continuerait en fond.
  const videoRefs = useRef<(HTMLVideoElement | null)[]>([]);
  useEffect(() => {
    videoRefs.current.forEach((el, i) => {
      if (!el) return;
      if (galleryOpen && i === active) {
        void el.play().catch(() => {
          /* lecture refusée par le navigateur : les contrôles restent là */
        });
      } else {
        el.pause();
      }
    });
  }, [galleryOpen, active]);

  const goTo = (i: number) =>
    trackRef.current?.scrollTo({ left: i * trackRef.current.clientWidth, behavior: "smooth" });

  // ---- Carrousel du héros (page produit) ----------------------------------
  const heroRef = useRef<HTMLDivElement>(null);
  const [heroActive, setHeroActive] = useState(0);
  const heroVideoRefs = useRef<(HTMLVideoElement | null)[]>([]);

  // Seule la vidéo visible tourne. Sans cela, chaque vidéo du produit
  // consommerait de la bande passante et de la batterie en parallèle — sur un
  // téléphone en 4G, c'est la page entière qui devient lente.
  // On coupe aussi tout pendant le plein écran : deux lectures simultanées du
  // même plan se dédoublent à l'écran.
  useEffect(() => {
    heroVideoRefs.current.forEach((el, i) => {
      if (!el) return;
      if (i === heroActive && !galleryOpen) {
        void el.play().catch(() => {
          /* lecture auto refusée : l'aperçu reste sur sa première image */
        });
      } else {
        el.pause();
      }
    });
  }, [heroActive, galleryOpen]);

  const heroGoTo = (i: number) =>
    heroRef.current?.scrollTo({ left: i * heroRef.current.clientWidth, behavior: "smooth" });

  // Fermeture par glissement vers le bas (« pull to dismiss »). On distingue
  // le geste vertical (fermeture) du swipe horizontal (natif, entre médias) :
  // `touchAction: pan-x` laisse le vertical à notre JS et l'horizontal au scroll.
  const dragStart = useRef<{ x: number; y: number } | null>(null);
  const dragAxis = useRef<"?" | "v" | "h">("?");
  const [dragY, setDragY] = useState(0);
  const dragging = useRef(false);

  const openGallery = (i: number) => { setActive(i); setDragY(0); setGalleryOpen(true); };
  const closeGallery = () => { setGalleryOpen(false); setDragY(0); };

  const onDragStart = (e: React.PointerEvent) => {
    dragStart.current = { x: e.clientX, y: e.clientY };
    dragAxis.current = "?";
    dragging.current = true;
  };
  const onDragMove = (e: React.PointerEvent) => {
    if (!dragStart.current) return;
    const dx = e.clientX - dragStart.current.x;
    const dy = e.clientY - dragStart.current.y;
    if (dragAxis.current === "?" && (Math.abs(dx) > 8 || Math.abs(dy) > 8))
      dragAxis.current = Math.abs(dy) > Math.abs(dx) ? "v" : "h";
    if (dragAxis.current === "v") setDragY(Math.max(0, dy));
  };
  const onDragEnd = () => {
    dragging.current = false;
    if (dragY > 110) closeGallery();
    else setDragY(0);
    dragStart.current = null;
    dragAxis.current = "?";
  };

  // Poignée centrale (rangée PRIX) : la tirer vers le bas ouvre la photo en
  // plein écran (le geste « débute au centre » — cf. maquette). touchAction:none
  // sur la poignée → glissement 100 % piloté par le JS, sans conflit de scroll.
  const pullStart = useRef<{ x: number; y: number } | null>(null);
  const pullAxis = useRef<"?" | "v" | "h">("?");
  const [pull, setPull] = useState(0);
  const PULL_OPEN = 56;

  const onPullDown = (e: React.PointerEvent) => {
    (e.currentTarget as HTMLElement).setPointerCapture?.(e.pointerId);
    pullStart.current = { x: e.clientX, y: e.clientY };
    pullAxis.current = "?";
  };
  const onPullMove = (e: React.PointerEvent) => {
    const s = pullStart.current;
    if (!s) return;
    const dx = e.clientX - s.x;
    const dy = e.clientY - s.y;
    if (pullAxis.current === "?" && (Math.abs(dx) > 5 || Math.abs(dy) > 5))
      pullAxis.current = Math.abs(dy) > Math.abs(dx) ? "v" : "h";
    if (pullAxis.current === "v" && dy > 0) setPull(Math.min(dy, 160));
  };
  const onPullEnd = () => {
    if (pull > PULL_OPEN) openGallery(0);
    setPull(0);
    pullStart.current = null;
    pullAxis.current = "?";
  };

  return (
    <div style={{ position: "absolute", inset: 0, background: "#fff", overflow: "hidden" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", overflowX: "hidden", overscrollBehaviorY: "contain", paddingBottom: "calc(112px + env(safe-area-inset-bottom, 0px))" }}>
        {/* ---------- HÉROS : CARROUSEL de tous les médias ----------
            Auparavant une seule photo fixe : les vidéos et les autres photos
            n'existaient que dans la visionneuse plein écran, derrière un bouton
            qu'il fallait deviner. Tout est désormais visible et balayable ici ;
            un appui ouvre toujours le plein écran, sur le média affiché. */}
        <div className="product-hero" style={{ position: "relative", overflow: "hidden", background: "#EFEAE5" }}>
          <div
            ref={heroRef}
            className="noscroll"
            onScroll={(e) =>
              setHeroActive(Math.round(e.currentTarget.scrollLeft / e.currentTarget.clientWidth))
            }
            style={{
              position: "absolute",
              inset: 0,
              display: "flex",
              overflowX: "auto",
              overflowY: "hidden",
              scrollSnapType: "x mandatory",
              transform: `scale(${1 + pull / 900})`,
              transition: pullStart.current ? "none" : "transform .28s ease",
            }}
          >
            {media.map((m, i) => (
              <div
                key={i}
                onClick={() => openGallery(i)}
                style={{ flex: "none", width: "100%", height: "100%", scrollSnapAlign: "center", position: "relative", cursor: "pointer" }}
              >
                {m.type === "image" ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img
                    src={m.src}
                    alt={`${product.name} ${i + 1}`}
                    draggable={false}
                    style={{ width: "100%", height: "100%", objectFit: "cover" }}
                  />
                ) : (
                  <video
                    ref={(el) => {
                      heroVideoRefs.current[i] = el;
                    }}
                    src={m.src}
                    muted
                    loop
                    playsInline
                    // Aperçu SANS son : c'est la seule lecture automatique
                    // qu'autorisent les navigateurs. Le son arrive au plein
                    // écran, déclenché par l'appui du client.
                    preload={i === heroActive ? "auto" : "metadata"}
                    style={{ width: "100%", height: "100%", objectFit: "cover" }}
                  />
                )}
              </div>
            ))}
          </div>
          {/* voile sombre en bas pour la lisibilité du titre */}
          <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg, rgba(15,10,8,.28) 0%, rgba(15,10,8,0) 26%, rgba(15,10,8,0) 52%, rgba(12,8,6,.72) 100%)", pointerEvents: "none" }} />

          {/* barre du haut : retour (gauche) + favori (droite), flottants */}
          <div style={{ position: "absolute", top: 0, left: 0, right: 0, display: "flex", alignItems: "center", justifyContent: "space-between", padding: "max(env(safe-area-inset-top, 0px), 14px) 20px 0" }}>
            <button
              // Repli sur le menu quand il n'y a rien derrière : la fiche est
              // souvent le PREMIER écran ouvert (QR d'un plat, lien partagé),
              // et `router.back()` seul n'y menait nulle part.
              onClick={goBack}
              style={{ width: 44, height: 44, borderRadius: 15, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 6px 16px rgba(0,0,0,.14)" }}
              aria-label="Retour"
            >
              <Icon name="chevronLeft" size={20} color="#222" strokeWidth={2.2} />
            </button>
            <FavoriteButton
              productId={product.id}
              initialFavorite={initialFavorite}
              variant="float"
              onError={setCartError}
            />
          </div>

          {/* Pas de bouton « lecture » : la vidéo démarre TOUTE SEULE (cf.
              heroVideoRefs plus haut). Un triangle posé sur une image qui joue
              déjà annonce une action qui n'a pas lieu d'être — il masquait le
              plat au centre du cadre, et son `pointerEvents: none` le rendait
              même intouchable. Le média se voit, c'est suffisant. */}

          {/* Pastilles + compteur : sans repère visible, rien n'indique qu'il y
              a d'autres médias à droite. */}
          {media.length > 1 && (
            <>
              <div style={{ position: "absolute", top: "max(env(safe-area-inset-top, 0px), 14px)", left: "50%", transform: "translateX(-50%)", height: 26, padding: "0 11px", borderRadius: 13, background: "rgba(20,15,12,.5)", backdropFilter: "blur(4px)", display: "flex", alignItems: "center", font: "600 12px var(--font)", color: "#fff" }}>
                {heroActive + 1} / {media.length}
              </div>
              <div style={{ position: "absolute", left: 0, right: 0, bottom: 116, display: "flex", justifyContent: "center", gap: 6 }}>
                {media.map((m, i) => (
                  <button
                    key={i}
                    onClick={() => heroGoTo(i)}
                    aria-label={`${m.type === "video" ? "Vidéo" : "Photo"} ${i + 1}`}
                    style={{
                      width: i === heroActive ? 20 : 7,
                      height: 7,
                      borderRadius: 4,
                      padding: 0,
                      border: "none",
                      background: i === heroActive ? "#fff" : "rgba(255,255,255,.5)",
                      transition: "width .25s ease, background .25s ease",
                    }}
                  />
                ))}
              </div>
            </>
          )}

          {/* note + titre superposés en bas du héros.
              La carte blanche remonte de 22 px (marginTop: -22) : sans marge
              basse suffisante, elle venait mordre sur le titre. 44 px laissent
              ~20 px d'air réellement visibles sous le nom du plat. */}
          <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "0 24px 44px" }}>
            <div style={{ display: "inline-flex", alignItems: "center", gap: 6, height: 28, padding: "0 11px", borderRadius: 14, background: "rgba(20,15,12,.5)", backdropFilter: "blur(4px)" }}>
              <Icon name="star" size={13} color={colors.star} />
              <span style={{ font: "700 12px var(--font)", color: "#fff" }}>{product.rating.toFixed(1)}</span>
              <span style={{ font: "500 12px var(--font)", color: "rgba(255,255,255,.75)" }}>· {product.reviewCount} avis</span>
            </div>
            <h1 style={{ margin: "10px 0 0", font: "700 34px/1.1 var(--font)", color: "#fff", textShadow: "0 2px 16px rgba(0,0,0,.4)" }}>{product.name}</h1>
          </div>
        </div>

        {/* ---------- CARTE BLANCHE remontée sur le bas du héros ---------- */}
        <div style={{ position: "relative", zIndex: 5, background: "#fff", marginTop: -22, borderTopLeftRadius: 28, borderTopRightRadius: 28, boxShadow: "0 -10px 26px rgba(23,19,28,.06)", paddingTop: 22 }}>
          {/* prix + poignée centrale (« ici ») + quantité */}
          <div style={{ position: "relative", display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, padding: "0 24px" }}>
            <div>
              <div style={{ font: "600 11px var(--font)", letterSpacing: ".08em", color: colors.inkMute }}>PRIX</div>
              <div style={{ marginTop: 3, color: colors.brand, display: "flex", alignItems: "baseline", gap: 8, flexWrap: "wrap" }}>
                <span style={{ font: "800 28px var(--font)" }}>
                  {price(product.promoPrice ?? product.price).replace(" DT", "")}
                </span>
                <span style={{ font: "600 14px var(--font)", marginLeft: -4 }}>DT</span>
                {/* Prix normal barré : c'est ce qui transforme un chiffre en
                    offre aux yeux du convive. */}
                {product.promoPrice !== undefined && (
                  <span style={{ font: "600 14px var(--font)", color: colors.inkMute, textDecoration: "line-through" }}>
                    {price(product.price)}
                  </span>
                )}
              </div>
            </div>

            {/* poignée centrale : tirer vers le bas (ou appuyer) pour agrandir la photo */}
            <button
              onPointerDown={onPullDown}
              onPointerMove={onPullMove}
              onPointerUp={onPullEnd}
              onPointerCancel={onPullEnd}
              onClick={() => openGallery(0)}
              aria-label="Agrandir la photo — tirez vers le bas ou appuyez"
              style={{
                position: "absolute",
                left: "50%",
                top: "50%",
                transform: `translate(calc(-50% - 26px), calc(-50% + ${pull * 0.35}px))`,
                transition: pullStart.current ? "background .15s" : "transform .28s ease, background .15s",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                width: 48,
                height: 30,
                borderRadius: 15,
                background: pull > PULL_OPEN ? colors.brand : colors.peachB,
                border: "none",
                cursor: "pointer",
                touchAction: "none",
                padding: 0,
              }}
            >
              {/* barre de préhension (grabber) : couleur adaptée à l'état */}
              <span style={{ width: 22, height: 4, borderRadius: 2, background: pull > PULL_OPEN ? "#fff" : colors.brand, transition: "background .15s" }} />
            </button>

            {/* Le compteur ne sert qu'à l'ajout : sans panier, choisir « 3 »
                ne mènerait nulle part. */}
            {!menuOnly && <QtyStepper initial={1} onChange={setQty} />}
          </div>

          <div style={{ height: 1, background: colors.line, margin: "20px 24px 0" }} />

          {/* description */}
          <div style={{ padding: "20px 24px 0" }}>
            <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 8 }}>Description</div>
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

          {/* ---- Types au choix (parfums…) --------------------------------
              Obligatoire avant l'ajout : le choix part dans order_items.note,
              c'est ce que liront la cuisine et le serveur. */}
          {variants.length > 0 && (
            <div style={{ padding: "18px 24px 0" }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 4 }}>
                Choisissez votre type <span style={{ color: colors.brand }}>*</span>
              </div>
              <div style={{ font: "500 12px var(--font)", color: colors.inkMute, marginBottom: 12 }}>
                {variant ? `Sélection : ${variant}` : "Obligatoire avant d'ajouter au panier"}
              </div>
              <div style={{ display: "flex", flexWrap: "wrap", gap: 8 }}>
                {variants.map((v) => {
                  const on = v === variant;
                  return (
                    <button
                      key={v}
                      type="button"
                      onClick={() => { setVariant(on ? null : v); setCartError(null); }}
                      style={{
                        padding: "10px 16px",
                        minHeight: 42,
                        borderRadius: 21,
                        border: `1.5px solid ${on ? colors.brand : "#EDEAE6"}`,
                        background: on ? "#FFF1EA" : "#fff",
                        color: on ? colors.brand : colors.ink,
                        font: `${on ? 700 : 600} 13px var(--font)`,
                        boxShadow: on ? "0 6px 14px rgba(23,19,28,.12)" : "0 3px 8px rgba(0,0,0,.04)",
                      }}
                    >
                      {on ? "✓ " : ""}{v}
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          {/* ---- Suppléments (optionnels, cumulables) ---------------------
              Chaque supplément affiche SON prix ; « Offert » quand il est à 0.
              Le total choisi est rappelé sous le titre. */}
          {supplements.length > 0 && (
            <div style={{ padding: "18px 24px 0" }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 4 }}>Suppléments</div>
              <div style={{ font: "500 12px var(--font)", color: colors.inkMute, marginBottom: 12 }}>
                {suppsCount
                  ? `${suppsCount} choisi${suppsCount > 1 ? "s" : ""}${suppsTotal > 0 ? ` · +${price(suppsTotal)}` : ""}`
                  : "Optionnels — ajoutez ce qui vous fait envie"}
              </div>
              <div style={{ display: "flex", flexWrap: "wrap", gap: 8 }}>
                {supplements.map((o) => {
                  const n = supps[o.name] ?? 0;
                  const on = n > 0;

                  // Pas encore choisi : une pastille simple, un seul geste.
                  if (!on)
                    return (
                      <button
                        key={o.name}
                        type="button"
                        onClick={() => changeSupp(o.name, 1)}
                        style={{
                          display: "inline-flex",
                          alignItems: "center",
                          gap: 7,
                          padding: "10px 14px",
                          minHeight: 42,
                          borderRadius: 21,
                          border: "1.5px solid #EDEAE6",
                          background: "#fff",
                          color: colors.ink,
                          font: "600 13px var(--font)",
                          boxShadow: "0 3px 8px rgba(0,0,0,.04)",
                        }}
                      >
                        + {o.name}
                        <span style={{ font: "600 11.5px var(--font)", color: colors.inkMute }}>
                          {o.price > 0 ? `+${price(o.price)}` : "Offert"}
                        </span>
                      </button>
                    );

                  // Choisi : la pastille devient un compteur. Le « − » porte
                  // une corbeille à 1 — retirer le supplément et descendre à
                  // zéro sont le même geste, autant le dire.
                  return (
                    <div
                      key={o.name}
                      style={{
                        display: "inline-flex",
                        alignItems: "center",
                        gap: 4,
                        padding: "4px 6px 4px 12px",
                        minHeight: 42,
                        borderRadius: 21,
                        border: `1.5px solid ${colors.brand}`,
                        background: "#FFF1EA",
                        color: colors.brand,
                        font: "700 13px var(--font)",
                        boxShadow: "0 6px 14px rgba(23,19,28,.12)",
                      }}
                    >
                      {o.name}
                      <span style={{ font: "600 11.5px var(--font)", marginRight: 2 }}>
                        {o.price > 0 ? `+${price(o.price * n)}` : "Offert"}
                      </span>
                      <button
                        type="button"
                        onClick={() => changeSupp(o.name, -1)}
                        aria-label={n === 1 ? `Retirer ${o.name}` : `Un ${o.name} de moins`}
                        style={{ width: 32, height: 32, borderRadius: 11, background: "#fff", color: colors.brand, font: "700 16px var(--font)", lineHeight: 0, display: "flex", alignItems: "center", justifyContent: "center" }}
                      >
                        {n === 1 ? (
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                            <path d="M3 6h18M8 6V4a1 1 0 011-1h6a1 1 0 011 1v2M6 6l1 15a1 1 0 001 1h8a1 1 0 001-1l1-15" />
                          </svg>
                        ) : (
                          "−"
                        )}
                      </button>
                      <span style={{ minWidth: 18, textAlign: "center", font: "800 14px var(--font)" }}>{n}</span>
                      <button
                        type="button"
                        onClick={() => changeSupp(o.name, 1)}
                        disabled={n >= SUPP_MAX}
                        aria-label={`Un ${o.name} de plus`}
                        style={{ width: 32, height: 32, borderRadius: 11, background: n >= SUPP_MAX ? "#EFE7E2" : colors.brand, color: "#fff", font: "700 16px var(--font)", lineHeight: 0, display: "flex", alignItems: "center", justifyContent: "center" }}
                      >
                        +
                      </button>
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {/* ingrédients — chips défilant horizontalement */}
          {product.ingredients.length > 0 && (
            <div style={{ padding: "22px 0 0" }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 12, padding: "0 24px" }}>Ingrédients</div>
              <div className="noscroll" style={{ display: "flex", gap: 9, overflowX: "auto", padding: "0 24px 4px" }}>
                {product.ingredients.map((ing) => (
                  <span
                    key={ing}
                    style={{ display: "inline-flex", alignItems: "center", gap: 7, flex: "none", background: "#fff", boxShadow: "0 4px 12px rgba(0,0,0,.06)", borderRadius: 20, padding: "9px 15px", font: "500 13px var(--font)", color: "#444", whiteSpace: "nowrap" }}
                  >
                    <span style={{ width: 7, height: 7, borderRadius: "50%", background: colors.brand, flex: "none" }} />
                    {ing}
                  </span>
                ))}
              </div>
            </div>
          )}

          {/* avis clients */}
          <div style={{ padding: "26px 24px 0" }}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 14 }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink }}>Avis clients</div>
              <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <Icon name="star" size={15} color={colors.star} />
                <span style={{ font: "700 14px var(--font)", color: colors.ink }}>{product.rating.toFixed(1)}</span>
                <span style={{ font: "500 12px var(--font)", color: colors.inkMute }}>· {product.reviewCount} avis</span>
              </div>
            </div>
            {reviews.length === 0 ? (
              <div style={{ background: "#fff", borderRadius: 18, padding: "16px 15px", boxShadow: "0 6px 16px rgba(0,0,0,.05)", font: "500 13px var(--font)", color: colors.inkMute, textAlign: "center" }}>
                Aucun avis pour l&apos;instant — soyez le premier à noter ce plat.
              </div>
            ) : (
              <div style={{ display: "flex", flexDirection: "column", gap: 11 }}>
                {(allReviews ? reviews : reviews.slice(0, 3)).map((r) => (
                  <div key={r.id} style={{ background: "#fff", borderRadius: 18, padding: "13px 15px", boxShadow: "0 6px 16px rgba(0,0,0,.05)" }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img loading="lazy" decoding="async" src={r.avatar} alt={r.author} style={{ width: 34, height: 34, borderRadius: "50%", objectFit: "cover" }} />
                      <div style={{ flex: 1 }}>
                        <div style={{ font: "600 13px var(--font)", color: colors.ink }}>{r.author}</div>
                        <div style={{ font: "500 11px var(--font)", color: colors.inkMute }}>{r.date}</div>
                      </div>
                      <div style={{ display: "flex", gap: 2 }} aria-label={`${r.rating} sur 5`}>
                        {Array.from({ length: 5 }).map((_, i) => (
                          <Icon key={i} name="star" size={13} color={i < r.rating ? colors.star : "#E2DCD3"} />
                        ))}
                      </div>
                    </div>
                    {r.text && <div style={{ font: "400 12px/1.5 var(--font)", color: "#5d574f", marginTop: 8 }}>{r.text}</div>}
                  </div>
                ))}

                {reviews.length > 3 && (
                  <button
                    type="button"
                    onClick={() => setAllReviews((v) => !v)}
                    style={{
                      height: 44,
                      borderRadius: 22,
                      border: `1.5px solid ${colors.brand}`,
                      background: "#fff",
                      color: colors.brand,
                      font: "700 13px var(--font)",
                      display: "flex",
                      alignItems: "center",
                      justifyContent: "center",
                      gap: 6,
                    }}
                  >
                    {allReviews ? "Réduire les avis" : `Voir les ${reviews.length} avis`}
                    <span style={{ transform: allReviews ? "rotate(180deg)" : "none", lineHeight: 1 }}>⌄</span>
                  </button>
                )}
              </div>
            )}
          </div>

          {/* plats similaires — cartes verticales (image + infos + ajout) */}
          {similar.length > 0 && (
            <div style={{ padding: "26px 0 24px 24px" }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 14 }}>Plats similaires</div>
              <div className="noscroll" style={{ display: "flex", gap: 14, overflowX: "auto", paddingRight: 24, paddingBottom: 4 }}>
                {similar.map((s) => (
                  <Link
                    key={s.slug}
                    href={`/produit/${s.slug}`}
                    style={{ flex: "0 0 auto", width: 168, background: "#fff", borderRadius: 20, boxShadow: "0 8px 20px rgba(23,19,28,.08)", overflow: "hidden", display: "block" }}
                  >
                    <div style={{ width: "100%", height: 108, overflow: "hidden" }}>
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img loading="lazy" decoding="async" src={thumb(s.image, 400, 300)} alt={s.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                    </div>
                    <div style={{ padding: "11px 12px 12px" }}>
                      <div style={{ font: "600 14px var(--font)", color: colors.ink, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{s.name}</div>
                      <div style={{ font: "400 11px var(--font)", color: colors.inkMute, margin: "3px 0 9px", whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{s.kitchen}</div>
                      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 8 }}>
                        <span style={{ font: "700 14px var(--font)", color: colors.brand }}>{price(s.price)}</span>
                        <AddToCartButton productId={s.id} productName={s.name} />
                      </div>
                    </div>
                  </Link>
                ))}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Barre d'action épinglée : toujours visible au-dessus du contenu qui
          défile dessous. Absente en carte seule — deux boutons inertes en bas
          d'écran se lisent comme une panne, pas comme un choix. */}
      {!menuOnly && (
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          bottom: 0,
          zIndex: 40,
          padding: "14px 24px calc(20px + env(safe-area-inset-bottom, 0px))",
          background: "rgba(255,255,255,.92)",
          backdropFilter: "blur(12px)",
          WebkitBackdropFilter: "blur(12px)",
          boxShadow: "0 -8px 24px rgba(23,19,28,.08)",
        }}
      >
        {/* « Ajouter » prend la largeur, le panier tient à sa droite — le même
            bouton rond que sur les autres écrans, sa pastille comprise, mais
            posé dans la barre plutôt que flottant au-dessus d'elle. */}
        <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
          <button
            onClick={handleAddToCart}
            disabled={adding}
            style={{ flex: 1, minWidth: 0, height: 58, borderRadius: 30, border: "none", background: colors.brand, color: "#fff", font: "700 15px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", gap: 8, boxShadow: "0 12px 26px rgba(23,19,28,.12)", opacity: adding || needsVariant ? 0.6 : 1 }}
          >
            {adding ? "Ajout…" : needsVariant ? "Choisissez un type" : "Ajouter au panier"}
          </button>
          <CartFab inline />
        </div>
      </div>
      )}

      {cartError && (
        <div
          role="alert"
          onClick={() => setCartError(null)}
          style={{ position: "absolute", left: 20, right: 20, bottom: "calc(100px + env(safe-area-inset-bottom, 0px))", zIndex: 55, background: "#FDECEC", color: "#D64545", borderRadius: 14, padding: "12px 16px", font: "500 13px var(--font)", boxShadow: "0 8px 20px rgba(0,0,0,.15)" }}
        >
          {cartError}
        </div>
      )}

      {/* fullscreen media gallery — glisser vers le bas pour fermer */}
      {galleryOpen && (
        <div
          onPointerDown={onDragStart}
          onPointerMove={onDragMove}
          onPointerUp={onDragEnd}
          onPointerCancel={onDragEnd}
          style={{ position: "absolute", inset: 0, zIndex: 60, background: `rgba(12,9,7,${Math.max(0.35, 0.97 - dragY / 500)})`, display: "flex", flexDirection: "column", touchAction: "pan-x" }}
        >
          <div
            style={{
              flex: 1,
              display: "flex",
              flexDirection: "column",
              minHeight: 0,
              transform: `translateY(${dragY}px)`,
              transition: dragging.current ? "none" : "transform .25s ease",
            }}
          >
            {/* poignée de glissement */}
            <div style={{ width: 40, height: 4, borderRadius: 2, background: "rgba(255,255,255,.4)", margin: "10px auto 0", flex: "none" }} />

            {/* header : compteur + fermer */}
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", padding: "10px 20px", flex: "none" }}>
              <span style={{ font: "600 14px var(--font)", color: "#fff" }}>
                {active + 1} / {media.length}
              </span>
              <button
                onClick={closeGallery}
                aria-label="Fermer"
                style={{ width: 38, height: 38, borderRadius: "50%", background: "rgba(255,255,255,.14)", display: "flex", alignItems: "center", justifyContent: "center" }}
              >
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4" strokeLinecap="round"><path d="M6 6l12 12M18 6L6 18" /></svg>
              </button>
            </div>

            {/* piste swipeable (scroll-snap horizontal) */}
            <div
              ref={trackRef}
              className="noscroll"
              onScroll={(e) =>
                setActive(Math.round(e.currentTarget.scrollLeft / e.currentTarget.clientWidth))
              }
              style={{ flex: 1, minHeight: 0, display: "flex", overflowX: "auto", overflowY: "hidden", scrollSnapType: "x mandatory", touchAction: "pan-x" }}
            >
              {media.map((m, i) => (
                <div
                  key={i}
                  style={{ flex: "none", width: "100%", height: "100%", scrollSnapAlign: "center", display: "flex", alignItems: "center", justifyContent: "center", padding: 14 }}
                >
                  {m.type === "image" ? (
                    <ZoomImage src={m.src} alt={`${product.name} ${i + 1}`} active={i === active} />
                  ) : (
                    <video
                      ref={(el) => {
                        videoRefs.current[i] = el;
                      }}
                      src={m.src}
                      controls
                      playsInline
                      // La diapo ACTIVE bufferise en avance (« auto ») pour un
                      // démarrage immédiat ; les autres ne chargent que leur
                      // première image (« metadata ») — pas de bande passante
                      // gaspillée sur des vidéos jamais regardées.
                      preload={i === active ? "auto" : "metadata"}
                      style={{ maxWidth: "100%", maxHeight: "100%", borderRadius: 18 }}
                    />
                  )}
                </div>
              ))}
            </div>

            {/* bande de miniatures photos / vidéos */}
            <div className="noscroll" style={{ display: "flex", gap: 10, padding: "14px 20px calc(24px + env(safe-area-inset-bottom, 0px))", overflowX: "auto", flex: "none", touchAction: "pan-x" }}>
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
                      {/* Miniature : « metadata » = première image seulement,
                          sinon le navigateur téléchargerait TOUTES les vidéos
                          rien que pour la bande de vignettes. */}
                      <video src={m.src} muted playsInline preload="metadata" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                      <span style={{ position: "absolute", inset: 0, display: "flex", alignItems: "center", justifyContent: "center", background: "rgba(0,0,0,.25)" }}>
                        <Icon name="play" size={15} color="#fff" />
                      </span>
                    </>
                  )}
                </button>
              ))}
            </div>
          </div>
        </div>
      )}

      <HomeIndicator color="#1a1a1a" />
    </div>
  );
}

/**
 * Photo zoomable de la visionneuse plein écran.
 *
 * Gestes : pincer pour zoomer (1× → 4×), double-tap pour agrandir /
 * réinitialiser, glisser pour se déplacer une fois zoomé, molette au bureau,
 * et bouton loupe en bas à droite. Tant que la photo est zoomée, les gestes
 * lui restent réservés (stopPropagation + touchAction none) : ni le swipe
 * entre médias ni la fermeture par glissement ne se déclenchent par accident.
 */
function ZoomImage({ src, alt, active }: { src: string; alt: string; active: boolean }) {
  const box = useRef<HTMLDivElement>(null);
  const [t, setT] = useState({ s: 1, x: 0, y: 0 });
  const [gesturing, setGesturing] = useState(false);
  const pointers = useRef(new Map<number, { x: number; y: number }>());
  const pinch = useRef<{ s: number; x: number; y: number; d: number; cx: number; cy: number } | null>(null);
  const pan = useRef<{ x: number; y: number; tx: number; ty: number } | null>(null);
  const lastTap = useRef({ t: 0, x: 0, y: 0 });

  const zoomed = t.s > 1.01;

  // Retour à l'échelle 1 dès que la photo n'est plus celle affichée
  // (swipe ou miniature vers un autre média).
  useEffect(() => {
    if (!active) setT({ s: 1, x: 0, y: 0 });
  }, [active]);

  /** Échelle bornée 1–4, déplacement borné aux bords de l'image. */
  const clamp = (next: { s: number; x: number; y: number }) => {
    const el = box.current;
    const s = Math.min(4, Math.max(1, next.s));
    const mx = el ? ((s - 1) * el.clientWidth) / 2 : 0;
    const my = el ? ((s - 1) * el.clientHeight) / 2 : 0;
    return { s, x: Math.min(mx, Math.max(-mx, next.x)), y: Math.min(my, Math.max(-my, next.y)) };
  };

  /** Zoom multiplicatif ancré sur un point (coordonnées relatives au centre). */
  const zoomBy = (cx: number, cy: number, factor: number) =>
    setT((cur) => {
      const ns = Math.min(4, Math.max(1, cur.s * factor));
      return clamp({ s: ns, x: cx - ((cx - cur.x) * ns) / cur.s, y: cy - ((cy - cur.y) * ns) / cur.s });
    });

  const rel = (p: { clientX: number; clientY: number }) => {
    const r = box.current!.getBoundingClientRect();
    return { x: p.clientX - r.left - r.width / 2, y: p.clientY - r.top - r.height / 2 };
  };

  const onDown = (e: React.PointerEvent) => {
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (zoomed || pointers.current.size === 2) {
      e.stopPropagation();
      // Capture : les mouvements restent adressés au cadre même si le doigt
      // ou la souris sort de la photo en cours de geste.
      (e.currentTarget as HTMLElement).setPointerCapture?.(e.pointerId);
    }
    setGesturing(true);
    if (pointers.current.size === 2) {
      const [a, b] = [...pointers.current.values()];
      const mid = rel({ clientX: (a.x + b.x) / 2, clientY: (a.y + b.y) / 2 });
      pinch.current = { s: t.s, x: t.x, y: t.y, d: Math.hypot(a.x - b.x, a.y - b.y), cx: mid.x, cy: mid.y };
      pan.current = null;
    } else if (zoomed) {
      pan.current = { x: e.clientX, y: e.clientY, tx: t.x, ty: t.y };
    }
  };

  const onMove = (e: React.PointerEvent) => {
    if (!pointers.current.has(e.pointerId)) return;
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (pinch.current && pointers.current.size >= 2) {
      e.stopPropagation();
      const [a, b] = [...pointers.current.values()];
      const p = pinch.current;
      const ns = Math.min(4, Math.max(1, (p.s * Math.hypot(a.x - b.x, a.y - b.y)) / p.d));
      const mid = rel({ clientX: (a.x + b.x) / 2, clientY: (a.y + b.y) / 2 });
      // Le point pincé reste sous les doigts ; le déplacement du milieu
      // du pincement déplace l'image d'autant.
      setT(clamp({ s: ns, x: mid.x - ((p.cx - p.x) * ns) / p.s, y: mid.y - ((p.cy - p.y) * ns) / p.s }));
    } else if (pan.current) {
      e.stopPropagation();
      const pn = pan.current;
      setT((cur) => clamp({ s: cur.s, x: pn.tx + e.clientX - pn.x, y: pn.ty + e.clientY - pn.y }));
    }
  };

  const release = (e: React.PointerEvent) => {
    pointers.current.delete(e.pointerId);
    if (pointers.current.size === 0) setGesturing(false);
    if (pinch.current) {
      if (pointers.current.size < 2) pinch.current = null;
      // Pincement relâché quasi à 1× → recalage net sur 1×.
      setT((cur) => (cur.s < 1.05 ? { s: 1, x: 0, y: 0 } : cur));
    }
    if (pan.current) {
      pan.current = null;
      e.stopPropagation();
    }
  };

  const onUp = (e: React.PointerEvent) => {
    const wasPinch = !!pinch.current;
    const wasPan = !!pan.current;
    release(e);
    if (wasPinch || wasPan) return;
    // Double-tap (ou double-clic) : agrandir vers le point touché / réinitialiser.
    const now = Date.now();
    const lt = lastTap.current;
    if (now - lt.t < 320 && Math.hypot(e.clientX - lt.x, e.clientY - lt.y) < 24) {
      const c = rel(e);
      if (zoomed) setT({ s: 1, x: 0, y: 0 });
      else zoomBy(c.x, c.y, 2.4);
      lastTap.current = { t: 0, x: 0, y: 0 };
    } else {
      lastTap.current = { t: now, x: e.clientX, y: e.clientY };
    }
  };

  return (
    <div
      ref={box}
      onPointerDown={onDown}
      onPointerMove={onMove}
      onPointerUp={onUp}
      onPointerCancel={release}
      onWheel={(e) => {
        const c = rel(e);
        zoomBy(c.x, c.y, Math.exp(-e.deltaY / 350));
      }}
      style={{
        position: "relative",
        width: "100%",
        height: "100%",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        overflow: "hidden",
        // Zoomé : tous les gestes sont pour la photo. À 1× : le swipe
        // horizontal natif entre médias reste possible.
        touchAction: zoomed ? "none" : "pan-x",
      }}
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={src}
        alt={alt}
        draggable={false}
        style={{
          maxWidth: "100%",
          maxHeight: "100%",
          objectFit: "contain",
          borderRadius: 18,
          pointerEvents: "none",
          transform: `translate(${t.x}px, ${t.y}px) scale(${t.s})`,
          transition: gesturing ? "none" : "transform .25s ease",
          willChange: "transform",
        }}
      />
      {/* Bouton loupe : zoom ×2.4 centré / réinitialiser — pour qui ne connaît
          pas les gestes. stopPropagation : ne pas déclencher la fermeture. */}
      <button
        type="button"
        onPointerDown={(e) => e.stopPropagation()}
        onPointerUp={(e) => e.stopPropagation()}
        onClick={(e) => {
          e.stopPropagation();
          setT((cur) => (cur.s > 1.01 ? { s: 1, x: 0, y: 0 } : clamp({ s: 2.4, x: 0, y: 0 })));
        }}
        aria-label={zoomed ? "Réinitialiser le zoom" : "Zoomer la photo"}
        style={{ position: "absolute", right: 12, bottom: 12, width: 40, height: 40, borderRadius: "50%", background: "rgba(255,255,255,.18)", border: "none", cursor: "pointer", display: "flex", alignItems: "center", justifyContent: "center", backdropFilter: "blur(4px)", WebkitBackdropFilter: "blur(4px)" }}
      >
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2" strokeLinecap="round">
          <circle cx="11" cy="11" r="7" />
          <path d="M20.5 20.5l-4-4" />
          {zoomed ? <path d="M8 11h6" /> : <path d="M11 8v6M8 11h6" />}
        </svg>
      </button>
    </div>
  );
}
