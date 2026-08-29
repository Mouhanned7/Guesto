import { publicClient } from "@/lib/supabase/public";
import { colors } from "@/lib/theme";
import { entrerDansRestaurant } from "@/lib/scan-actions";
import StatusBar from "@/components/device/StatusBar";

/**
 * Écran de secours : « quel restaurant ? ».
 *
 * Il remplace la page d'erreur qui s'affichait quand le contexte de scan ne
 * désignait aucun établissement connu — cookie expiré au bout de 8 h, lien
 * ouvert sans passer par `/t/`, QR d'un restaurant supprimé, ou simplement une
 * ouverture directe du domaine. Le convive lisait alors « Restaurant
 * introuvable » et n'avait aucun geste à faire ; ici, il désigne sa maison et
 * l'app repart.
 *
 * Composant SERVEUR : la liste est publique (RLS ouverte à `anon`), elle n'a
 * besoin d'aucun état côté navigateur. Chaque ligne est un `<form>` — une
 * Server Action qui redirige ne peut pas être appelée depuis un `onClick`.
 */
export default async function RestaurantPicker() {
  const { data, error } = await publicClient
    .from("restaurants")
    .select("id, slug, name, city, cuisine, logo_url")
    .order("name");

  const restaurants = (data ?? []) as {
    id: string;
    slug: string;
    name: string;
    city: string | null;
    cuisine: string | null;
    logo_url: string | null;
  }[];

  return (
    <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", background: "transparent" }}>
      <StatusBar />

      <div style={{ padding: "18px 24px 6px" }}>
        <div style={{ font: "700 24px/1.2 var(--font)", color: colors.ink }}>Où êtes-vous&nbsp;?</div>
        <div style={{ font: "400 13px/1.6 var(--font)", color: colors.inkMute, marginTop: 6 }}>
          Nous n&apos;avons pas reconnu le QR de votre table. Choisissez votre
          restaurant pour voir sa carte — vous pourrez toujours scanner le QR
          de la table ensuite.
        </div>
      </div>

      <div className="noscroll" style={{ flex: 1, minHeight: 0, overflowY: "auto", padding: "12px 24px calc(24px + env(safe-area-inset-bottom, 0px))" }}>
        {error || restaurants.length === 0 ? (
          <div style={{ background: "#fff", borderRadius: 18, padding: "20px 18px", font: "500 13px/1.7 var(--font)", color: colors.inkMute, textAlign: "center" }}>
            Aucun restaurant n&apos;est joignable pour le moment. Scannez le QR
            posé sur votre table, ou réessayez dans un instant.
          </div>
        ) : (
          restaurants.map((r) => (
            <form key={r.id} action={entrerDansRestaurant}>
              <input type="hidden" name="slug" value={r.slug} />
              <button
                type="submit"
                style={{ width: "100%", display: "flex", alignItems: "center", gap: 14, background: "#fff", border: "none", textAlign: "left", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "13px 15px", marginBottom: 12, cursor: "pointer" }}
              >
                <span style={{ width: 46, height: 46, borderRadius: 14, flex: "none", overflow: "hidden", background: "#F3F0EC", display: "flex", alignItems: "center", justifyContent: "center" }}>
                  {r.logo_url ? (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img src={r.logo_url} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                  ) : (
                    <span style={{ font: "800 17px var(--font)", color: colors.brand }}>
                      {r.name.slice(0, 1).toUpperCase()}
                    </span>
                  )}
                </span>
                <span style={{ flex: 1, minWidth: 0 }}>
                  <span style={{ display: "block", font: "700 15px var(--font)", color: colors.ink, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                    {r.name}
                  </span>
                  <span style={{ display: "block", font: "400 12.5px var(--font)", color: colors.inkMute, marginTop: 2 }}>
                    {[r.cuisine, r.city].filter(Boolean).join(" · ") || "Voir la carte"}
                  </span>
                </span>
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke={colors.inkMute} strokeWidth="2" style={{ flex: "none" }}>
                  <path d="M9 6l6 6-6 6" />
                </svg>
              </button>
            </form>
          ))
        )}
      </div>
    </div>
  );
}
