import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import StarRating from "@/components/ui/StarRating";
import SocialLinks from "@/components/ui/SocialLinks";
import { colors } from "@/lib/theme";
import { getRestaurant, getRestaurantReviews } from "@/data/restaurant";
import { getProducts } from "@/data/products";

/**
 * Profil public du restaurant — ouvert depuis le logo de l'accueil client.
 * Photos = les visuels du MENU (couverture + photos produits), c'est-à-dire
 * exactement ce que l'owner gère depuis le back-office ; avis = notes
 * « restaurant » laissées par les clients après paiement.
 */
export default async function RestaurantProfilePage() {
  const restaurant = await getRestaurant();
  const [reviews, products] = await Promise.all([
    getRestaurantReviews(restaurant.id),
    getProducts(),
  ]);

  // Photos du profil : la GALERIE DÉDIÉE du restaurant (back-office →
  // Personnalisation → Photos du restaurant) en priorité ; tant qu'elle est
  // vide, repli sur les photos des produits du menu pour ne jamais laisser la
  // section vide.
  const photos = restaurant.galleryPhotos.length
    ? restaurant.galleryPhotos.slice(0, 12)
    : [...new Set(products.flatMap((p) => [p.image, ...(p.gallery ?? [])]))]
        .filter((src) => src && !src.startsWith("data:") && !src.includes("food-1"))
        .slice(0, 12);

  return (
    <div style={{ position: "absolute", inset: 0, background: "#F6F5F4", display: "flex", flexDirection: "column" }}>
      <div className="noscroll" style={{ flex: 1, overflowY: "auto" }}>
        {/* ---- héros : photo de couverture -------------------------------- */}
        <div style={{ position: "relative", height: 210, background: "#15100C" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.cover} alt="" style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover", opacity: 0.85 }} />
          <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg, rgba(15,9,6,.45) 0%, rgba(15,9,6,0) 40%, rgba(246,245,244,1) 100%)" }} />
          <div style={{ position: "relative" }}>
            <StatusBar color="#fff" />
            <div style={{ padding: "14px 24px 0" }}>
              <BackButton size={40} />
            </div>
          </div>
        </div>

        {/* ---- identité ---------------------------------------------------- */}
        <div style={{ padding: "0 24px", marginTop: -34, position: "relative", textAlign: "center" }}>
          <div style={{ width: 76, height: 76, margin: "0 auto" }}>
            {restaurant.hasLogo ? (
              /* Logo sans cartouche blanc — les PNG détourés s'affichent tels quels. */
              /* eslint-disable-next-line @next/next/no-img-element */
              <img src={restaurant.logo} alt={restaurant.name} style={{ width: "100%", height: "100%", objectFit: "contain", filter: "drop-shadow(0 10px 22px rgba(23,19,28,.22))" }} />
            ) : (
              <div style={{ width: "100%", height: "100%", borderRadius: 15, background: "#15100C", display: "flex", alignItems: "center", justifyContent: "center", font: "800 26px var(--font)", color: "var(--brand, #F4682E)" }}>
                {(restaurant.name || "G").charAt(0).toUpperCase()}
              </div>
            )}
          </div>
          <div style={{ font: "800 22px var(--font)", color: colors.ink, marginTop: 12 }}>{restaurant.name}</div>
          {(restaurant.cuisine || restaurant.city) && (
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 3 }}>
              {[restaurant.cuisine, restaurant.city].filter(Boolean).join(" · ")}
            </div>
          )}
          <div style={{ display: "inline-flex", alignItems: "center", gap: 8, marginTop: 10, background: "#fff", borderRadius: 999, padding: "8px 16px", boxShadow: "0 6px 16px rgba(0,0,0,.06)" }}>
            <Icon name="star" size={15} color={colors.star} />
            <span style={{ font: "700 14px var(--font)", color: colors.ink }}>
              {restaurant.reviewCount > 0 ? restaurant.rating.toFixed(1) : "Nouveau"}
            </span>
            <span style={{ font: "500 12px var(--font)", color: colors.inkMute }}>
              {restaurant.reviewCount > 0
                ? `· ${restaurant.reviewCount} avis`
                : "· aucun avis pour l'instant"}
            </span>
          </div>
        </div>

        {/* ---- réseaux sociaux, AVANT les photos --------------------------
            Le client vient de découvrir le restaurant : c'est là qu'un avis
            Google ou un abonnement a le plus de chances d'aboutir. */}
        {(restaurant.googleMapsUrl || restaurant.instagramUrl || restaurant.facebookUrl) && (
          <div style={{ padding: "24px 24px 0" }}>
            <SocialLinks
              googleMapsUrl={restaurant.googleMapsUrl}
              instagramUrl={restaurant.instagramUrl}
              facebookUrl={restaurant.facebookUrl}
            />
          </div>
        )}

        {/* ---- photos (gérées depuis le back-office) ----------------------- */}
        {photos.length > 0 && (
          <>
            <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", padding: "26px 24px 0" }}>
              <span style={{ font: "700 17px var(--font)", color: colors.ink }}>Photos</span>
              <span style={{ font: "400 12px var(--font)", color: colors.inkMute }}>{photos.length} photo{photos.length > 1 ? "s" : ""}</span>
            </div>
            <div className="noscroll" style={{ display: "flex", gap: 12, padding: "14px 24px 4px", overflowX: "auto" }}>
              {photos.map((src, i) => (
                <div key={src} style={{ width: 132, height: 132, borderRadius: 18, overflow: "hidden", flex: "none", boxShadow: "0 6px 16px rgba(0,0,0,.08)" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img loading="lazy" decoding="async" src={src} alt={`Photo ${i + 1}`} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                </div>
              ))}
            </div>
          </>
        )}

        {/* ---- avis clients ------------------------------------------------ */}
        <div style={{ padding: "26px 24px 40px" }}>
          <div style={{ font: "700 17px var(--font)", color: colors.ink, marginBottom: 14 }}>
            Avis des clients
          </div>


          {reviews.length === 0 && (
            <div style={{ background: "#fff", borderRadius: 18, padding: "26px 20px", textAlign: "center", boxShadow: "0 6px 16px rgba(0,0,0,.06)" }}>
              <div style={{ fontSize: 30 }}>⭐</div>
              <div style={{ font: "600 14px var(--font)", color: colors.ink, marginTop: 8 }}>Pas encore d&apos;avis</div>
              <div style={{ font: "400 12.5px/1.5 var(--font)", color: colors.inkMute, marginTop: 4 }}>
                Les avis laissés après le repas apparaîtront ici.
              </div>
            </div>
          )}

          <div style={{ display: "flex", flexDirection: "column", gap: 12 }}>
            {reviews.map((r, i) => (
              <div key={i} style={{ background: "#fff", borderRadius: 18, padding: "15px 17px", boxShadow: "0 6px 16px rgba(0,0,0,.06)" }}>
                <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
                  <StarRating value={r.rating} />
                  <span style={{ font: "400 11.5px var(--font)", color: colors.inkMute }}>{r.date}</span>
                </div>
                {r.comment && (
                  <div style={{ font: "400 13.5px/1.6 var(--font)", color: colors.ink, marginTop: 9 }}>
                    « {r.comment} »
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
