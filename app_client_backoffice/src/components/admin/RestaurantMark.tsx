/**
 * Pastille d'identité du restaurant dans le back-office : son logo, ou son
 * initiale tant qu'aucun logo n'est publié. Remplace la photo de compte du
 * propriétaire — c'est l'établissement qui est représenté, pas la personne.
 *
 * `contain` sur fond neutre : les logos PNG détourés ne sont ni rognés ni
 * posés sur un cartouche blanc.
 */
export default function RestaurantMark({
  logo,
  name,
  size = 38,
  radius = 11,
}: {
  logo?: string;
  name: string;
  size?: number;
  radius?: number;
}) {
  const common: React.CSSProperties = {
    width: size,
    height: size,
    borderRadius: radius,
    flex: "none",
    display: "flex",
    alignItems: "center",
    justifyContent: "center",
    overflow: "hidden",
  };

  if (!logo) {
    return (
      <div style={{ ...common, background: "#2C2532" }}>
        <span style={{ font: `800 ${Math.round(size * 0.45)}px var(--font)`, color: "#F4682E" }}>
          {(name || "G").charAt(0).toUpperCase()}
        </span>
      </div>
    );
  }

  return (
    <div style={{ ...common, background: "rgba(255,255,255,.08)" }}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={logo} alt={name} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
    </div>
  );
}
