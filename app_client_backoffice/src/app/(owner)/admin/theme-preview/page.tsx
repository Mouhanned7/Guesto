import Icon from "@/components/ui/Icon";
import { IMG } from "@/data/images";
import { price } from "@/lib/format";
import { FONT_CSS } from "@/lib/theme";

/**
 * Aperçu statique du thème pour l'éditeur (/admin/theme) — chargé dans le
 * cadre téléphone en iframe.
 *
 * Maquette figée du menu client (mêmes composants visuels que /menu) rendue
 * SANS aucun appel Supabase ni auth : l'ancien aperçu embarquait la vraie
 * app client, dont le rendu (≈7 requêtes Supabase) échouait dès que le
 * réseau flanchait → l'iframe se rechargeait en boucle infinie. Ici tout
 * est local et piloté par l'URL, donc instantané et incassable.
 *
 * Hors du groupe (panel) : pas de sidebar. Exclue du proxy (voir
 * src/proxy.ts) : pas d'aller-retour Supabase Auth à chaque réglage.
 *
 * Query params : primary, secondary, font, name, logo — envoyés en direct
 * par ThemeEditor à chaque réglage (l'iframe se recharge, quelques ms).
 */

export const metadata = { title: "Aperçu du thème — Guesto", robots: { index: false } };

const HEX = /^#[0-9A-Fa-f]{6}$/;

const DISHES = [
  { name: "Couscous royal", image: IMG.curry, price: 32.5, rating: 4.8 },
  { name: "Pizza 4 fromages", image: IMG.pizza, price: 24, rating: 4.6 },
  { name: "Burger maison", image: IMG.burger, price: 18.5, rating: 4.7 },
];

const CATEGORIES = [
  { name: "Plats", image: IMG.grill },
  { name: "Pizzas", image: IMG.pizza },
  { name: "Burgers", image: IMG.burger },
  { name: "Desserts", image: IMG.chocoLava },
  { name: "Boissons", image: IMG.coffee },
  { name: "Tacos", image: IMG.tacos },
];

export default async function ThemePreviewPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const pick = (key: string) => {
    const v = params[key];
    return typeof v === "string" ? v : "";
  };

  // Garde-fous : couleurs hex strictes (styles inline), texte borné.
  const primary = HEX.test(pick("primary")) ? pick("primary") : "#F4682E";
  const secondary = HEX.test(pick("secondary")) ? pick("secondary") : "#F8964F";
  const fontCss = FONT_CSS[pick("font")] ?? FONT_CSS.Poppins;
  const name = pick("name").slice(0, 60) || "Mon restaurant";
  const rawLogo = pick("logo");
  // blob: = fichier fraîchement choisi dans l'éditeur (même origine).
  const logo = /^(blob:|https?:\/\/|\/)/.test(rawLogo) ? rawLogo : "";
  const initialLetter = name.charAt(0).toUpperCase();

  const softBadge = `${primary}26`; // tint ~15% pour pastilles/onglet actif

  return (
    // pointerEvents none : maquette totalement inerte — rien n'est cliquable.
    <div style={{ position: "absolute", inset: 0, background: "#fff", display: "flex", flexDirection: "column", fontFamily: fontCss, pointerEvents: "none", userSelect: "none" }}>
      <div className="noscroll" style={{ flex: 1, overflowY: "auto", position: "relative" }}>
        {/* bandeau teinté du haut, dérivé de la couleur primaire */}
        <div style={{ position: "absolute", top: 0, left: 0, right: 0, height: 300, background: `linear-gradient(180deg, ${primary}2E 0%, ${primary}0F 62%, transparent 100%)` }} />

        <div style={{ position: "relative" }}>
          {/* spacer safe-area (cf. StatusBar) */}
          <div aria-hidden style={{ height: 14, flex: "0 0 auto" }} />

          {/* brand row */}
          <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 24px 0" }}>
            {/* Même rendu que l'app client : logo sans cartouche blanc,
                « contain » pour les PNG détourés. */}
            <div style={{ width: 44, height: 44, borderRadius: 13, display: "flex", alignItems: "center", justifyContent: "center", flex: "none", overflow: "hidden" }}>
              {logo ? (
                /* eslint-disable-next-line @next/next/no-img-element */
                <img src={logo} alt={name} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
              ) : (
                <span style={{ font: `800 20px ${fontCss}`, color: primary }}>{initialLetter}</span>
              )}
            </div>
            <div style={{ flex: 1, textAlign: "center", lineHeight: 1.3 }}>
              <div style={{ font: `600 20px ${fontCss}`, color: "#222" }}>{name}</div>
              <div style={{ display: "inline-flex", alignItems: "center", gap: 5, marginTop: 5, padding: "3px 11px", borderRadius: 13, background: softBadge }}>
                <Icon name="utensils" size={13} color={primary} strokeWidth={2} />
                <span style={{ font: `600 12px ${fontCss}`, color: primary }}>Table 2</span>
              </div>
            </div>
            <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", flex: "none", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
              {/* avatar par défaut aux couleurs du thème en cours d'édition */}
              <svg viewBox="0 0 96 96" style={{ width: "100%", height: "100%", display: "block" }} aria-label="Profil">
                <rect width="96" height="96" fill="#fff" />
                <rect width="96" height="96" fill={primary} opacity=".13" />
                <circle cx="48" cy="38" r="16" fill={primary} />
                <path d="M16 96c0-17.7 14.3-32 32-32s32 14.3 32 32" fill={primary} />
              </svg>
            </div>
          </div>

          {/* offre à la une */}
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", padding: "22px 24px 0" }}>
            <span style={{ font: `700 19px ${fontCss}`, color: "#1A1520" }}>À la une</span>
          </div>
          <div style={{ margin: "14px 24px 0" }}>
            {/* dégradé primaire → secondaire, comme l'OfferBanner de l'app client */}
            <div style={{ width: "100%", height: 138, background: `linear-gradient(135deg, ${primary} 0%, ${secondary} 100%)`, borderRadius: 24, position: "relative", overflow: "hidden", display: "flex", alignItems: "center" }}>
              <div style={{ paddingLeft: 24, paddingRight: 148, color: "#fff", zIndex: 1, minWidth: 0 }}>
                <div style={{ font: `800 26px/1.15 ${fontCss}`, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>-20%</div>
                <div style={{ font: `600 14px/1.25 ${fontCss}`, marginTop: 5 }}>Offre du moment</div>
                <span style={{ display: "inline-flex", alignItems: "center", gap: 5, marginTop: 10, padding: "5px 11px", borderRadius: 20, background: "rgba(255,255,255,.22)", font: `700 11px ${fontCss}`, color: "#fff" }}>
                  En profiter ›
                </span>
              </div>
              <div style={{ position: "absolute", right: 18, top: "50%", transform: "translateY(-50%)", width: 118, height: 118, borderRadius: "50%", overflow: "hidden", boxShadow: "0 8px 20px rgba(0,0,0,.2)" }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={IMG.sushi} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
              </div>
              <div style={{ position: "absolute", left: -30, bottom: -40, width: 160, height: 160, borderRadius: "50%", background: "rgba(255,255,255,.08)" }} />
            </div>
          </div>

          {/* populaires */}
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", padding: "22px 24px 0" }}>
            <span style={{ font: `700 19px ${fontCss}`, color: "#1A1520" }}>Les plus populaires</span>
            <span style={{ font: `500 13px ${fontCss}`, color: primary }}>Voir tout ›</span>
          </div>
          <div className="noscroll" style={{ display: "flex", gap: 16, padding: "16px 24px 4px", overflowX: "auto" }}>
            {DISHES.map((d) => (
              <div key={d.name} style={{ position: "relative", width: 168, height: 210, flex: "none", borderRadius: 22, overflow: "hidden", boxShadow: "0 10px 26px rgba(23,19,28,.18)" }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={d.image} alt={d.name} style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover" }} />
                <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg, rgba(15,10,8,.18) 0%, rgba(15,10,8,0) 34%, rgba(15,10,8,.42) 64%, rgba(12,8,6,.9) 100%)" }} />
                <div style={{ position: "absolute", top: 10, left: 10, display: "flex", alignItems: "center", gap: 3, height: 24, padding: "0 8px", borderRadius: 12, background: "rgba(20,15,12,.5)" }}>
                  <Icon name="star" size={12} color="#F6C34C" />
                  <span style={{ font: `700 11px ${fontCss}`, color: "#fff" }}>{d.rating.toFixed(1)}</span>
                </div>
                <div style={{ position: "absolute", top: 10, right: 10, width: 28, height: 28, borderRadius: "50%", background: "rgba(20,15,12,.4)", display: "flex", alignItems: "center", justifyContent: "center" }}>
                  <Icon name="heart" size={14} color="#fff" />
                </div>
                <div style={{ position: "absolute", left: 13, right: 13, bottom: 13, display: "flex", alignItems: "flex-end", justifyContent: "space-between", gap: 8 }}>
                  <div style={{ minWidth: 0 }}>
                    <div style={{ font: `600 14px ${fontCss}`, color: "#fff", lineHeight: 1.25, marginBottom: 5 }}>{d.name}</div>
                    <div style={{ font: `800 16px ${fontCss}`, color: "#fff" }}>{price(d.price)}</div>
                  </div>
                  <div style={{ width: 32, height: 32, borderRadius: "50%", background: primary, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
                    <Icon name="plus" size={16} color="#fff" strokeWidth={2.4} />
                  </div>
                </div>
              </div>
            ))}
          </div>

          {/* catégories */}
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", padding: "22px 24px 0" }}>
            <span style={{ font: `700 19px ${fontCss}`, color: "#1A1520" }}>Mes catégories</span>
            <span style={{ font: `500 13px ${fontCss}`, color: "#9A9299" }}>{CATEGORIES.length} catégories</span>
          </div>
          <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr", gap: 14, padding: "16px 24px 0" }}>
            {CATEGORIES.map((c) => (
              <div key={c.name} style={{ textAlign: "center" }}>
                <div style={{ width: "100%", aspectRatio: "1", borderRadius: 18, overflow: "hidden", boxShadow: "0 6px 16px rgba(0,0,0,.10)" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={c.image} alt={c.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                </div>
                <div style={{ font: `600 12px ${fontCss}`, color: "#333", marginTop: 7 }}>{c.name}</div>
              </div>
            ))}
          </div>

          <div style={{ height: 116 }} />
        </div>
      </div>

      {/* bouton messagerie flottant */}
      <div style={{ position: "absolute", right: 18, bottom: 100, width: 56, height: 56, borderRadius: "50%", background: primary, display: "flex", alignItems: "center", justifyContent: "center", boxShadow: `0 10px 24px ${primary}73`, zIndex: 5 }}>
        <Icon name="message" size={26} color="#fff" strokeWidth={1.9} />
        <span style={{ position: "absolute", top: -2, right: -2, minWidth: 20, height: 20, padding: "0 5px", borderRadius: 10, background: "#1F8A5B", color: "#fff", font: `700 11px ${fontCss}`, display: "flex", alignItems: "center", justifyContent: "center", border: "2px solid #fff" }}>
          3
        </span>
      </div>

      {/* barre d'onglets flottante */}
      <nav style={{ position: "absolute", bottom: 16, left: "50%", transform: "translateX(-50%)", display: "flex", alignItems: "center", gap: 4, height: 60, padding: "0 8px", borderRadius: 30, background: "#fff", boxShadow: "0 14px 34px rgba(23,19,28,.18), 0 2px 8px rgba(0,0,0,.05)", zIndex: 30 }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: 8, height: 44, padding: "0 16px", borderRadius: 22, background: softBadge }}>
          <Icon name="home" size={20} color={primary} strokeWidth={1.9} />
          <span style={{ font: `600 14px ${fontCss}`, color: primary }}>Home</span>
        </div>
        {(["heartOutline", "cart", "user"] as const).map((icon) => (
          <div key={icon} style={{ display: "flex", alignItems: "center", justifyContent: "center", height: 44, width: 44 }}>
            <Icon name={icon} size={23} color="#b9b6bd" strokeWidth={1.9} />
          </div>
        ))}
      </nav>
    </div>
  );
}
