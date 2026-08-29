import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { getAdminMenu, getRemoteTableToken, getOwner, type AdminProduct } from "@/data/admin";
import { toggleProductAvailability, toggleProductOffer } from "@/lib/admin-actions";
import CategoryBoard from "@/components/admin/CategoryBoard";
import OfferGrid from "@/components/admin/OfferGrid";
import ProductForm from "@/components/admin/ProductForm";
import ShareProduct from "@/components/admin/ShareProduct";

const isOffer = (p: AdminProduct) => p.promoPrice !== null || !!p.badge;

/** Vue « Catégories » : elle prend la place de la grille, à droite du rail. */
const CATS_VIEW = "categories";

export default async function MenuPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const activeCategory = typeof params.cat === "string" ? params.cat : "";
  const productParam = typeof params.produit === "string" ? params.produit : "";
  const showCategories = activeCategory === CATS_VIEW;

  // Les deux ensemble : le jeton « En ligne » alimente le partage de chaque
  // produit, il n'a pas à attendre le menu.
  const [{ categories, products }, remoteToken, owner] = await Promise.all([
    getAdminMenu(),
    getRemoteTableToken(),
    getOwner(),
  ]);

  // Les offres, DANS L'ORDRE OÙ LE CLIENT LES VOIT — la première est celle de
  // l'encart d'accueil. Même règle que `getOfferProducts` côté client : les
  // rangs posés à la main d'abord ; tant qu'aucun n'existe (patch
  // supabase/offres-ordre.sql pas encore joué), l'ancienne promo « À la une »
  // tient la tête. Sans cette symétrie, les flèches déplaceraient une liste
  // qui ne serait pas celle du convive.
  const rawOffers = products.filter(isOffer);
  const ranked = rawOffers.some((p) => p.offerRank !== null);
  const offers = [...rawOffers].sort((a, b) =>
    ranked
      ? (a.offerRank ?? Number.MAX_SAFE_INTEGER) - (b.offerRank ?? Number.MAX_SAFE_INTEGER)
      : Number(b.featured) - Number(a.featured),
  );

  const inactive = products.filter((p) => !p.available);
  const shown =
    activeCategory === "offres"
      ? offers
      : activeCategory === "inactifs"
        ? inactive
        : activeCategory && !showCategories
          ? products.filter((p) => p.categoryId === activeCategory)
          : products;

  const editedProduct =
    productParam && productParam !== "nouveau"
      ? products.find((p) => p.id === productParam) ?? null
      : null;
  const formOpen = productParam === "nouveau" || !!editedProduct;

  const railItem = (active: boolean): React.CSSProperties => ({
    display: "flex",
    alignItems: "center",
    gap: 10,
    padding: "11px 14px",
    borderRadius: 12,
    marginBottom: 4,
    background: active ? "#FCEAE2" : "transparent",
    color: active ? colors.brand : "#5C5560",
    font: "600 13px var(--font)",
  });

  const headerBtn: React.CSSProperties = {
    display: "flex",
    alignItems: "center",
    gap: 8,
    padding: "0 16px",
    height: 44,
    border: "1px solid #E4DFDA",
    borderRadius: 13,
    background: "#fff",
    color: "#5C5560",
    font: "600 13px var(--font)",
  };

  return (
    <div>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 14, flexWrap: "wrap" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Menu</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
            {products.length} produits · {categories.length} catégories · {offers.length} en offre
          </div>
        </div>
        {/* `flexWrap` : sur mobile les actions se répartissent sur deux lignes
            au lieu de déborder hors de l'écran. */}
        <div style={{ display: "flex", gap: 11, flexWrap: "wrap" }}>
          {/* exports — CSV téléchargé, PDF via la vue imprimable */}
          <a href="/admin/menu/export" title="Télécharger le menu en CSV (Excel)" style={headerBtn}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M12 3v12M7 10l5 5 5-5" /><path d="M4 17v2a2 2 0 002 2h12a2 2 0 002-2v-2" /></svg>
            CSV
          </a>
          <a href="/admin/imprimer-menu" target="_blank" title="Menu PDF présentable (imprimer / enregistrer en PDF)" style={headerBtn}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M6 9V3h12v6" /><rect x="4" y="9" width="16" height="8" rx="2" /><path d="M7 17h10v4H7z" /></svg>
            PDF
          </a>
          <Link href="/admin/menu?produit=nouveau" style={{ display: "flex", alignItems: "center", gap: 8, padding: "0 18px", height: 44, borderRadius: 13, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}>
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.4"><path d="M12 5v14M5 12h14" /></svg>
            Ajouter un produit
          </Link>
        </div>
      </div>

      {/* Sur mobile, `menu-layout` empile les deux colonnes et `menu-rail`
          transforme la liste des catégories en bandeau défilant : une colonne
          fixe de 210 px mangerait plus de la moitié d'un écran de 360 px. */}
      <div className="menu-layout" style={{ display: "flex", gap: 24, marginTop: 22 }}>
        {/* category rail */}
        <div className="menu-rail" style={{ width: 210, flex: "none" }}>
          <Link href="/admin/menu" style={railItem(!activeCategory)}>
            Tout le menu
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: !activeCategory ? colors.brand : "#9A9299" }}>{products.length}</span>
          </Link>
          <Link href="/admin/menu?cat=offres" style={railItem(activeCategory === "offres")}>
            🏷️ Offres
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: activeCategory === "offres" ? colors.brand : "#9A9299" }}>{offers.length}</span>
          </Link>
          <Link href="/admin/menu?cat=inactifs" style={railItem(activeCategory === "inactifs")}>
            Inactifs
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: activeCategory === "inactifs" ? colors.brand : "#9A9299" }}>{inactive.length}</span>
          </Link>
          {/* Gérer les catégories est une VUE du menu comme une autre : elle
              s'ouvre à droite, à la place de la grille — plus de fenêtre
              modale posée par-dessus la carte. */}
          <Link href={`/admin/menu?cat=${CATS_VIEW}`} style={railItem(showCategories)}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" style={{ flex: "none" }}>
              <path d="M4 6h16M4 12h16M4 18h10" />
            </svg>
            Catégories
            <span style={{ marginLeft: "auto", font: "500 12px var(--font)", color: showCategories ? colors.brand : "#9A9299" }}>{categories.length}</span>
          </Link>

          <div style={{ height: 1, background: "#ECE8E4", margin: "10px 6px" }} />

          {/* Le rail ne sert qu'à FILTRER : créer / modifier / réordonner /
              masquer / supprimer se fait dans « Catégories », au-dessus. */}
          {categories.map((c) => {
            const active = c.id === activeCategory;
            return (
              <Link key={c.id} href={`/admin/menu?cat=${c.id}`} style={{ ...railItem(active), opacity: c.active ? 1 : 0.55 }}>
                {c.imageUrl ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img loading="lazy" src={c.imageUrl} alt="" style={{ width: 24, height: 24, borderRadius: 7, objectFit: "cover", flex: "none", filter: c.active ? "none" : "grayscale(.7)" }} />
                ) : c.emoji ? (
                  <span style={{ width: 24, textAlign: "center", flex: "none" }}>{c.emoji}</span>
                ) : null}
                <span style={{ overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>{c.name}</span>
                {!c.active && (
                  <span title="Masquée dans l'app client" aria-label="Masquée" style={{ flex: "none", display: "flex", alignItems: "center" }}>
                    <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2">
                      <path d="M3 3l18 18M10.6 5.2A9.9 9.9 0 0112 5c5 0 9 4.5 9 7 0 .9-.6 2.1-1.6 3.2M6.3 6.7C3.9 8.2 3 10.2 3 12c0 2.5 4 7 9 7 1.6 0 3-.4 4.2-1" />
                    </svg>
                  </span>
                )}
                <span style={{ marginLeft: "auto", font: `${active ? 600 : 500} 12px var(--font)`, color: active ? colors.brand : "#9A9299" }}>{c.count}</span>
              </Link>
            );
          })}
        </div>

        {/* volet de droite : catégories, ou grille de produits */}
        <div style={{ flex: 1, minWidth: 0 }}>
          {showCategories ? (
            <CategoryBoard categories={categories} />
          ) : (
            <>
              {/* Ce que l'owner cherche à savoir en ouvrant « Offres » : quelle
                  promo son client voit en premier. On le dit, plutôt que de le
                  laisser deviner à l'usage. */}
              {activeCategory === "offres" && shown.length > 1 && (
                <div style={{ padding: "12px 16px", borderRadius: 14, background: "#FCEAE2", font: "500 12.5px/1.6 var(--font)", color: "#8A4322", marginBottom: 16 }}>
                  La <strong>1re offre</strong> est celle qui s&apos;affiche sur l&apos;accueil de
                  l&apos;app client. Faites glisser une carte par sa poignée pour
                  changer l&apos;ordre.
                </div>
              )}

              {/* Vue « Offres » : grille CLIENTE, réordonnable au glisser. Les
                  autres vues n'ont pas d'ordre à régler et restent rendues côté
                  serveur — pas de JavaScript pour rien. */}
              {activeCategory === "offres" && shown.length > 0 && (
                <OfferGrid offers={offers} restaurantColor={owner.restaurantColor} />
              )}

              {shown.length === 0 && (
                <div style={{ padding: "34px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
                  {activeCategory === "offres"
                    ? "Aucune offre — l'étoile d'un produit le met en offre en un appui."
                    : activeCategory === "inactifs"
                      ? "Aucun produit inactif — l'interrupteur d'un produit le range ici sans le supprimer."
                      : "Aucun produit dans cette catégorie."}
                </div>
              )}
              <div style={{ display: activeCategory === "offres" ? "none" : "grid", gridTemplateColumns: "repeat(3,1fr)", gap: 18 }}>
                {(activeCategory === "offres" ? [] : shown).map((p) => {
                  const offer = isOffer(p);
                  return (
                    <div key={p.id} style={{ position: "relative", background: "#fff", borderRadius: 18, overflow: "hidden", boxShadow: "0 8px 22px rgba(23,19,28,.05)", opacity: p.available ? 1 : 0.82 }}>
                      <Link href={`/admin/menu?${activeCategory ? `cat=${activeCategory}&` : ""}produit=${p.id}`} style={{ display: "block", height: 120, position: "relative" }}>
                        {/* eslint-disable-next-line @next/next/no-img-element */}
                        <img loading="lazy" decoding="async" src={p.image} alt={p.name} style={{ width: "100%", height: "100%", objectFit: "cover", filter: p.available ? "none" : "grayscale(.7)" }} />
                        <span style={{ position: "absolute", top: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: p.available ? "#E7F6EC" : "#F0EDEA", color: p.available ? "#1F9D5B" : "#8b8490", font: "600 10px var(--font)" }}>
                          {p.available ? "Actif" : "Inactif"}
                        </span>
                        {offer && (
                          <span style={{ position: "absolute", bottom: 12, left: 12, padding: "4px 10px", borderRadius: 9, background: colors.brand, color: "#fff", font: "700 10px var(--font)" }}>
                            {p.badge || "Offre"}
                          </span>
                        )}
                        <span style={{ position: "absolute", top: 12, right: 12, padding: "4px 10px", borderRadius: 9, background: "rgba(23,19,28,.55)", color: "#fff", font: "600 10px var(--font)" }}>
                          Modifier
                        </span>
                      </Link>

                      {/* PARTAGER ce plat : lien, QR, réseaux. À gauche de
                          l'étoile, hors du lien de la carte. */}
                      <div style={{ position: "absolute", top: 84, right: 54 }}>
                        <ShareProduct
                          remoteToken={remoteToken}
                          productSlug={p.slug}
                          productName={p.name}
                          restaurantName={owner.restaurantName}
                          restaurantLogo={owner.restaurantLogo}
                          restaurantColor={owner.restaurantColor}
                        />
                      </div>

                      {/* ÉTOILE — entrée/sortie des offres, en un appui. Hors du
                          lien (un bouton ne s'imbrique pas dans un <a>), posée
                          au coin bas-droit de la photo. */}
                      <form action={toggleProductOffer} style={{ position: "absolute", top: 84, right: 12 }}>
                        <input type="hidden" name="id" value={p.id} />
                        <input type="hidden" name="offer" value={offer ? "false" : "true"} />
                        <button
                          type="submit"
                          title={
                            offer
                              ? `Retirer « ${p.name} » des offres — le badge et le prix promo sont effacés, le prix normal revient.`
                              : `Mettre « ${p.name} » dans les offres — le prix ne change pas ; ouvrez la fiche pour poser un prix promo.`
                          }
                          aria-label={offer ? `Retirer ${p.name} des offres` : `Mettre ${p.name} en offre`}
                          style={{ width: 34, height: 34, borderRadius: "50%", border: "none", cursor: "pointer", padding: 0, background: offer ? colors.brand : "#fff", boxShadow: "0 4px 12px rgba(23,19,28,.18)", display: "flex", alignItems: "center", justifyContent: "center" }}
                        >
                          <svg width="17" height="17" viewBox="0 0 24 24" fill={offer ? "#fff" : "none"} stroke={offer ? "#fff" : "#9A9299"} strokeWidth="1.9" strokeLinejoin="round">
                            <path d="M12 3l2.7 5.6 6.1.8-4.5 4.3 1.1 6.1L12 16.9l-5.4 2.9 1.1-6.1L3.2 9.4l6.1-.8z" />
                          </svg>
                        </button>
                      </form>

                      <div style={{ padding: 14 }}>
                        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "start", gap: 8 }}>
                          <div style={{ font: "600 14px var(--font)", color: "#1A1520", flex: 1, minWidth: 0 }}>{p.name}</div>
                          {/* interrupteur actif/inactif — le produit reste en place, jamais supprimé */}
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

                          {/* Marque discrète, non cliquable : la promo mise en
                              avant sur l'accueil du client est la PREMIÈRE de
                              la vue « Offres ». Un seul réglage — les flèches
                              ci-dessous — au lieu de deux qui pouvaient se
                              contredire. */}
                          {p.featured && (
                            <span title="Promo mise en avant sur l'accueil de l'app client" style={{ marginLeft: "auto", flex: "none", padding: "3px 8px", borderRadius: 8, background: "#FCEAE2", color: colors.brand, font: "700 10px var(--font)" }}>
                              Accueil
                            </span>
                          )}
                        </div>

                      </div>
                    </div>
                  );
                })}

                {activeCategory !== "inactifs" && activeCategory !== "offres" && (
                  <Link href="/admin/menu?produit=nouveau" style={{ border: "2px dashed #D8D1CB", borderRadius: 18, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 9, minHeight: 190 }}>
                    <div style={{ width: 46, height: 46, borderRadius: 14, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center" }}>
                      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
                    </div>
                    <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Ajouter un produit</span>
                  </Link>
                )}
              </div>
            </>
          )}
        </div>
      </div>

      {formOpen && (
        <ProductForm
          product={editedProduct}
          categories={categories}
          defaultCategoryId={
            activeCategory && activeCategory !== "offres" && activeCategory !== "inactifs" && !showCategories
              ? activeCategory
              : undefined
          }
        />
      )}
    </div>
  );
}
