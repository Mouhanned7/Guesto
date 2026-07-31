/**
 * Affiché INSTANTANÉMENT pendant le rendu serveur d'un écran client.
 *
 * Sans ce fichier, les routes dynamiques (cookies Supabase) ne sont pas
 * préchargées par <Link> et l'ancienne page reste figée jusqu'à la réponse
 * du serveur — la navigation paraît morte. Avec lui, Next précharge le
 * squelette et l'affiche dès le clic pendant que les données arrivent.
 */
export default function ClientLoading() {
  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "#fff",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
      }}
    >
      <div
        role="status"
        aria-label="Chargement…"
        style={{
          width: 44,
          height: 44,
          borderRadius: "50%",
          border: "3px solid color-mix(in srgb, var(--brand, #F4682E) 16%, #fff)",
          borderTopColor: "var(--brand, #F4682E)",
          animation: "loaderSpin .7s linear infinite",
        }}
      />
    </div>
  );
}
