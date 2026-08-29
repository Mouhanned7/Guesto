import Link from "next/link";
import { Suspense } from "react";
import StatusBar from "@/components/device/StatusBar";
import MessagingFab from "@/components/navigation/MessagingFab";
import MenuArrivalToast from "@/components/menu/MenuArrivalToast";
import SectionHeader from "@/components/ui/SectionHeader";
import Icon from "@/components/ui/Icon";
import DishCard from "@/components/menu/DishCard";
import CategoryTile from "@/components/menu/CategoryTile";
import OfferBanner from "@/components/menu/OfferBanner";
import { gradients, colors } from "@/lib/theme";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";
import { getCategories } from "@/data/categories";
import { getPopularProducts, getOfferProducts } from "@/data/products";
import { getFavoriteIds } from "@/data/favorites";
import { getUnreadMessageCount } from "@/data/messages";

export default async function MenuHomePage() {
  const [restaurant, currentUser, categories, popularProducts, favoriteIds, unread, offers] = await Promise.all([
    getRestaurant(),
    getCurrentUser(),
    getCategories(),
    getPopularProducts(),
    getFavoriteIds(),
    getUnreadMessageCount(),
    getOfferProducts(),
  ]);

  // Carte seule : la page masque elle-même ce qui mène à la commande.
  const menuOnly = restaurant.menuOnly;

  return (
    <div style={{ position: "absolute", inset: 0, background: "transparent", display: "flex", flexDirection: "column" }}>
      <Suspense fallback={null}>
        <MenuArrivalToast />
      </Suspense>
      <div className="noscroll" style={{ flex: 1, overflowY: "auto", position: "relative" }}>
        <div
          style={{
            position: "absolute",
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            background: gradients.peach,
          }}
        />

        <div style={{ position: "relative" }}>
          <StatusBar time="10:40" />

          {/* brand row */}
          <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 24px 0" }}>
            {/* Logo → profil public du restaurant (photos + avis). */}
            <Link
              href="/restaurant"
              aria-label={`Profil de ${restaurant.name}`}
              className="tap"
              style={{
                width: 44,
                height: 44,
                borderRadius: 13,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                flex: "none",
                overflow: "hidden",
              }}
            >
              {restaurant.hasLogo ? (
                /* Fond transparent + « contain » : les logos PNG détourés
                   s'affichent sans cartouche blanc ni recadrage. */
                /* eslint-disable-next-line @next/next/no-img-element */
                <img src={restaurant.logo} alt={restaurant.name} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
              ) : (
                /* Pas encore de logo : l'initiale du restaurant, jamais le logo Guesto. */
                <span style={{ font: "800 20px var(--font)", color: "var(--brand, #F4682E)" }}>
                  {(restaurant.name || "G").charAt(0).toUpperCase()}
                </span>
              )}
            </Link>
            <div style={{ flex: 1, minWidth: 0, textAlign: "center" }}>
              <div style={{ font: "700 19px var(--font)", color: colors.ink, letterSpacing: "-.01em", whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>
                {restaurant.name}
              </div>
              {/* méta : table + note — cliquables (panier / notation), avec
                  retour visuel au tap et passage à la ligne sur petit écran. */}
              <div style={{ display: "inline-flex", alignItems: "center", justifyContent: "center", gap: 9, marginTop: 7, flexWrap: "wrap" }}>
                {/* CARTE SEULE : la pastille reste — elle dit à quelle table
                    on est assis — mais elle ne mène plus au panier, qui
                    n'existe pas. Un lien vers un écran fermé renverrait le
                    client sur le menu, ce qui ressemble à un bug. */}
                {menuOnly ? (
                  <span
                    style={{ display: "inline-flex", alignItems: "center", gap: 5, padding: "4px 11px", borderRadius: 999, background: "color-mix(in srgb, var(--brand, #F4682E) 12%, #fff)" }}
                  >
                    <Icon name="utensils" size={12} color={colors.brand} strokeWidth={2} />
                    <span style={{ font: "600 12px var(--font)", color: colors.brand }}>Table {restaurant.table}</span>
                  </span>
                ) : (
                  <Link
                    href="/panier"
                    className="tap"
                    aria-label={`Table ${restaurant.table} — voir ma commande`}
                    style={{ display: "inline-flex", alignItems: "center", gap: 5, padding: "4px 11px", borderRadius: 999, background: "color-mix(in srgb, var(--brand, #F4682E) 12%, #fff)" }}
                  >
                    <Icon name="utensils" size={12} color={colors.brand} strokeWidth={2} />
                    <span style={{ font: "600 12px var(--font)", color: colors.brand }}>Table {restaurant.table}</span>
                  </Link>
                )}
                {restaurant.reviewCount > 0 && (
                  <>
                    <span style={{ width: 3, height: 3, borderRadius: "50%", background: "#D8D2CC", flex: "none" }} />
                    <Link
                      href="/notation"
                      className="tap"
                      aria-label={`Note ${restaurant.rating.toFixed(1)} sur 5 (${restaurant.reviewCount} avis) — noter ma visite`}
                      style={{ display: "inline-flex", alignItems: "center", gap: 4, padding: "4px 6px", borderRadius: 999 }}
                    >
                      <Icon name="star" size={13} color={colors.star} />
                      <span style={{ font: "700 12px var(--font)", color: colors.ink }}>{restaurant.rating.toFixed(1)}</span>
                      <span style={{ font: "500 11px var(--font)", color: colors.inkMute }}>({restaurant.reviewCount} avis)</span>
                    </Link>
                  </>
                )}
              </div>
            </div>
            <Link
              href="/profil"
              style={{
                width: 44,
                height: 44,
                borderRadius: "50%",
                overflow: "hidden",
                flex: "none",
                boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)",
              }}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={currentUser.avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
            </Link>
          </div>

          {/* special offers — dynamiques (plats badgés côté back-office) */}
          {offers.length > 0 && (
            <>
              <SectionHeader title="À la une" />
              <OfferBanner offers={offers} />
            </>
          )}

          {/* popular food */}
          {/* « Voir tout » ouvre le CLASSEMENT, et non plus la première
              catégorie de la carte : celle-ci se trouvait là par son rang dans
              le menu, sans le moindre rapport avec ce que les convives
              commandent le plus. */}
          <SectionHeader title="Les plus populaires" action="Voir tout ›" href="/populaires" />
          <div style={{ display: "flex", gap: 16, padding: "16px 24px 4px", overflowX: "auto" }} className="noscroll">
            {popularProducts.map((p) => (
              <DishCard key={p.slug} product={p} width={168} height={210} fixed favorite={favoriteIds.has(p.id)} />
            ))}
          </div>

          {/* categories */}
          <SectionHeader title="Mes catégories" action={`${categories.length} catégories`} muted />
          {/* 3 tuiles par ligne sur téléphone, davantage dès la tablette. */}
          <div className="category-grid" style={{ padding: "16px 24px 0" }}>
            {categories.map((c) => (
              <CategoryTile
                key={c.slug}
                name={c.name}
                image={c.image}
                href={`/categorie/${c.slug}`}
              />
            ))}
          </div>

          <div style={{ height: 116 }} />
        </div>
      </div>

      {/* Messages : AU-DESSUS du panier, et sur le seul accueil. Écrire au
          restaurant est un geste rare ; l'afficher sur chaque écran lui
          donnait le même poids qu'au panier, consulté à chaque plat.
          Carte seule : personne au bout du fil, il disparaît. */}
      {!restaurant.menuOnly && <MessagingFab count={unread} />}
    </div>
  );
}
