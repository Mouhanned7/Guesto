import Link from "next/link";
import { colors } from "@/lib/theme";

/**
 * Encart « À la une » : une offre dynamique gérée depuis le back-office (les
 * produits portant un badge promo). Peut regrouper plusieurs plats. Au clic →
 * la page /offres, directement.
 *
 * AUCUN COMPTE N'EST DEMANDÉ. L'invité voyait auparavant « Créez un compte
 * gratuit pour profiter de cette offre » à la place du lien — ce qui
 * contredisait la règle du produit : le convive commande sans compte (session
 * anonyme posée au scan du QR), et le compte ne lui est proposé qu'avant le
 * paiement, pour les points. Réclamer une inscription devant une promotion,
 * c'est perdre le client au moment précis où il allait commander.
 */
type OfferItem = {
  slug: string;
  name: string;
  price: number;
  image: string;
  badge?: string;
};

export default function OfferBanner({ offers }: { offers: OfferItem[] }) {
  const first = offers[0];
  if (!first) return null;

  const many = offers.length > 1;
  // Le NOM de la première offre, toujours. « 3 offres à saisir » ne disait pas
  // laquelle était mise en avant : l'owner qui range ses offres depuis le
  // back-office ne voyait aucun changement ici. Le compte reste, en second.
  const title = many ? `${first.name} · +${offers.length - 1} autre${offers.length > 2 ? "s" : ""}` : first.name;

  return (
    <div style={{ margin: "14px 24px 0" }}>
      {/* DIRECTEMENT la page des offres. Une pop-up s'intercalait, avec un
          aperçu des plats et un bouton « Voir les offres » : deux gestes et
          une attente pour arriver au même endroit, sur l'écran où le convive
          venait justement de dire ce qu'il voulait. */}
      <Link
          href="/offres"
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
      </Link>
    </div>
  );
}
