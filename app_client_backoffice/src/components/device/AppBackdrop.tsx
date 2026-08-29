/**
 * Fond de l'App Client — le dégradé du thème du restaurant, et rien d'autre
 * qu'une ombre discrète au coin bas gauche.
 *
 * Monté UNE FOIS dans le layout client, derrière tous les écrans : chaque
 * écran est transparent et laisse voir ce fond, au lieu de repeindre son
 * propre aplat. Un seul endroit à régler, et le fond ne « saute » pas d'un
 * écran à l'autre pendant la navigation.
 *
 * Il n'y a volontairement AUCUN motif : le fond d'une app de commande porte du
 * texte, des prix et des photos de plats sur toute sa surface. Tout ce qui s'y
 * ajoute se retrouve tôt ou tard derrière une ligne à lire.
 *
 * `aria-hidden` + `pointerEvents: none` : purement décoratif, il ne doit rien
 * intercepter et n'a rien à dire à un lecteur d'écran.
 */
export default function AppBackdrop() {
  return (
    <div
      aria-hidden
      style={{
        position: "absolute",
        inset: 0,
        zIndex: 0,
        pointerEvents: "none",
        overflow: "hidden",
        // Repli opaque : si le dégradé ne peignait pas, les écrans
        // transparents laisseraient voir le blanc de la page.
        background: "#F6F5F4",
      }}
    >
      {/* Dégradé principal : la teinte du restaurant en haut, le papier neutre
          en bas — c'est le dégradé que portaient déjà les écrans, remonté ici. */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "linear-gradient(180deg, color-mix(in srgb, var(--brand, #F4682E) 26%, #fff) 0%, color-mix(in srgb, var(--brand, #F4682E) 11%, #fff) 17%, #F7F6F5 32%, #F6F5F4 100%)",
        }}
      />

      {/* La petite ombre du coin bas gauche : elle donne du poids au bas de
          l'écran, là où le dégradé s'est éteint et où la surface devient
          parfaitement plate. Très diffuse et sans bord net — elle se remarque
          si on l'enlève, pas si elle est là. */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(58% 34% at 0% 100%, rgba(23,19,28,.10) 0%, rgba(23,19,28,.04) 42%, transparent 72%)",
        }}
      />
    </div>
  );
}
