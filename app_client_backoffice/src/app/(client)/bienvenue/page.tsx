import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import HomeIndicator from "@/components/device/HomeIndicator";
import AutoAdvance from "@/components/navigation/AutoAdvance";
import Icon from "@/components/ui/Icon";
import { IMG } from "@/data/images";
import { colors } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";
import { getShowcaseProducts } from "@/data/products";

/**
 * Bulles positionnées en % de la zone disponible : l'écran s'adapte à toutes
 * les tailles de téléphone, le texte reste toujours sous les bulles.
 */
// Emplacements/animations des bulles (le visuel) ; les PHOTOS viennent des
// produits les plus demandés (dynamique, cf. getShowcaseProducts).
const spots = [
  { left: "5%", top: "10%", w: "26%", bg: "#d9a06a", anim: "floatB 5.6s ease-in-out infinite" },
  { left: "27%", top: "27%", w: "40%", bg: "#c8763c", anim: "floatA 7s ease-in-out infinite" },
  { right: "4%", top: "14%", w: "26%", bg: "#7a4a2b", anim: "floatC 6.4s ease-in-out -1s infinite" },
  { left: "5%", bottom: "20%", w: "16%", bg: "#9c6a3c", anim: "floatC 4.8s ease-in-out infinite" },
  { left: "26%", bottom: "2%", w: "26%", bg: "#7fae54", anim: "floatB 5.4s ease-in-out -2s infinite" },
  { right: "3%", bottom: "9%", w: "33%", bg: "#5a3a22", anim: "floatA 6.8s ease-in-out -1.5s infinite" },
] as const;

export default async function WelcomePage() {
  const [restaurant, showcase] = await Promise.all([
    getRestaurant(),
    getShowcaseProducts(spots.length),
  ]);
  return (
    <AutoAdvance href="/menu" delayMs={5000}>
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "#15100c",
        overflow: "hidden",
        display: "flex",
        flexDirection: "column",
      }}
    >
      {/* Arrière-plan choisi par le restaurant (back-office/superadmin →
          personnalisation) — repli sur le visuel Guesto par défaut. */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={restaurant.cover}
        alt=""
        style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover" }}
      />
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "linear-gradient(180deg, rgba(20,12,8,.55) 0%, rgba(20,12,8,.30) 35%, rgba(20,12,8,.55) 70%, rgba(15,9,6,.88) 100%)",
        }}
      />

      <div style={{ position: "relative", zIndex: 5 }}>
        <StatusBar time="10:40" color="#fff" />
      </div>

      {/* Badge de marque : carte blanche + logo « contain » seul (sans le nom,
          déjà affiché dans le titre « Bienvenue chez … »). Dans le FLUX (sous
          la safe-area, au-dessus des bulles) : aucun chevauchement avec
          l'encoche ni avec les bulles, quelle que soit la taille d'écran. */}
      <div
        style={{
          position: "relative",
          zIndex: 6,
          alignSelf: "center",
          margin: "10px 0 4px",
        }}
      >
        {restaurant.hasLogo ? (
          /* Logo affiché SANS cartouche blanc : les PNG détourés flottent
             directement sur la photo d'accueil. */
          /* eslint-disable-next-line @next/next/no-img-element */
          <img
            src={restaurant.logo}
            alt={restaurant.name}
            style={{
              width: 56,
              height: 56,
              objectFit: "contain",
              display: "block",
              filter: "drop-shadow(0 6px 14px rgba(0,0,0,.45))",
            }}
          />
        ) : (
          /* Pas encore de logo : l'initiale du restaurant, jamais le logo Guesto. */
          <div style={{ width: 46, height: 46, borderRadius: 12, background: "#15100C", display: "flex", alignItems: "center", justifyContent: "center", font: "800 22px var(--font)", color: "var(--brand, #F4682E)" }}>
            {(restaurant.name || "G").charAt(0).toUpperCase()}
          </div>
        )}
      </div>

      {/* bulles flottantes = les produits les plus demandés (dynamique) */}
      <div style={{ position: "relative", flex: 1, minHeight: 0, zIndex: 4 }}>
        {spots.map((c, i) => {
          const product = showcase.length ? showcase[i % showcase.length] : undefined;
          const img = product?.image ?? IMG.food1;
          return (
            <div
              key={i}
              style={{
                position: "absolute",
                left: "left" in c ? c.left : undefined,
                right: "right" in c ? c.right : undefined,
                top: "top" in c ? c.top : undefined,
                bottom: "bottom" in c ? c.bottom : undefined,
                width: c.w,
                aspectRatio: "1",
                borderRadius: "50%",
                background: c.bg,
                overflow: "hidden",
                boxShadow: "0 0 0 4px #fff, 0 20px 34px rgba(0,0,0,.5), 0 0 38px rgba(150,120,255,.28)",
                animation: c.anim,
                willChange: "transform",
              }}
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={img} alt={product?.name ?? ""} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
            </div>
          );
        })}
      </div>

      {/* text + buttons — in normal flow, always below the circles */}
      <div style={{ position: "relative", zIndex: 6, padding: "18px 30px 40px" }}>
        <h1
          style={{
            margin: "0 0 20px",
            textAlign: "center",
            font: "800 34px/1.12 var(--font)",
            // Blanc, et non la couleur du restaurant : le titre est posé sur la
            // photo d'arrière-plan, dont la teinte varie d'un établissement à
            // l'autre. Le blanc tient sur n'importe laquelle ; une couleur de
            // marque sombre disparaissait sur une photo sombre.
            color: "#fff",
            textShadow: "0 2px 20px rgba(0,0,0,.45)",
          }}
        >
          Bienvenue chez
          <br />
          {restaurant.name} !
        </h1>

        <div style={{ display: "flex", flexDirection: "column", alignItems: "stretch", gap: 14 }}>
          <Link
            href="/menu"
            style={{
              display: "grid",
              justifyItems: "center",
              color: "#fff",
              animation: "menuScale 2s ease-in-out infinite",
            }}
          >
            <span style={{ font: "700 18px var(--font)", letterSpacing: "2.4px" }}>
              &lt;&lt;&lt; View Menu &gt;&gt;&gt;
            </span>
          </Link>

          <Link
            href="/inscription"
            style={{
              position: "relative",
              overflow: "hidden",
              height: 60,
              borderRadius: 30,
              background: "rgba(255,255,255,.10)",
              backdropFilter: "blur(6px)",
              border: "1.5px solid rgba(255,255,255,.30)",
              display: "flex",
              alignItems: "center",
              gap: 12,
              padding: "0 18px",
              textAlign: "left",
            }}
          >
            <span
              style={{
                width: 38,
                height: 38,
                borderRadius: "50%",
                background: colors.brand,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                flex: "0 0 auto",
                animation: "menuPulse 1.6s ease-in-out infinite",
              }}
            >
              <Icon name="gift" size={20} color="#fff" strokeWidth={2} />
            </span>
            <span style={{ display: "flex", flexDirection: "column", lineHeight: 1.25 }}>
              <span style={{ font: "700 15px var(--font)", color: "#fff" }}>Create an account</span>
              <span style={{ font: "500 11.5px var(--font)", color: "rgba(255,255,255,.75)" }}>
                Win more discounts &amp; coupons
              </span>
            </span>
          </Link>
        </div>
      </div>

      <HomeIndicator color="rgba(255,255,255,.85)" />
    </div>
    </AutoAdvance>
  );
}
