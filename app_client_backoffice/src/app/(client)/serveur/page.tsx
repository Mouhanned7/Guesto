import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { getAssignedServer } from "@/data/messages";
import { getServerPublicReviews, type PublicServerReview } from "@/data/server-reviews";

/**
 * Profil public du SERVEUR de la table : note moyenne ET contenu des avis
 * clients (texte, auteur, ancienneté) — pas seulement le nombre d'étoiles.
 * Accessible depuis l'en-tête de la messagerie.
 */
export default async function ServerProfilePage() {
  const server = await getAssignedServer();
  const rating = server ? await getServerPublicReviews(server.id) : null;

  return (
    <div style={{ position: "absolute", inset: 0, background: "transparent", display: "flex", flexDirection: "column" }}>
      <StatusBar />
      <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 24px 12px" }}>
        <BackButton size={40} />
        <span style={{ font: "700 18px var(--font)", color: colors.ink }}>Votre serveur</span>
      </div>

      <div className="noscroll" style={{ flex: 1, minHeight: 0, overflowY: "auto", padding: "4px 24px calc(110px + env(safe-area-inset-bottom, 0px))" }}>
        {!server || !rating ? (
          <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: "34px 24px", textAlign: "center" }}>
            <div style={{ font: "700 16px var(--font)", color: colors.ink }}>Aucun serveur assigné</div>
            <div style={{ font: "400 13px/1.6 var(--font)", color: colors.inkMute, marginTop: 6 }}>
              Le profil de votre serveur apparaîtra ici dès qu'un serveur sera assigné à votre table.
            </div>
          </div>
        ) : (
          <>
            {/* ---- Carte identité + note moyenne ------------------------- */}
            <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 20, display: "flex", alignItems: "center", gap: 15 }}>
              <div style={{ width: 66, height: 66, borderRadius: "50%", overflow: "hidden", flex: "none", background: "color-mix(in srgb, var(--brand, #F4682E) 14%, #fff)", display: "flex", alignItems: "center", justifyContent: "center" }}>
                {server.avatar ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img src={server.avatar} alt={server.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                ) : (
                  <span style={{ font: "800 24px var(--font)", color: colors.brand }}>
                    {server.name.charAt(0).toUpperCase()}
                  </span>
                )}
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ font: "700 18px var(--font)", color: colors.ink }}>{server.name}</div>
                <div style={{ display: "flex", alignItems: "center", gap: 6, marginTop: 5 }}>
                  <Stars value={Math.round(rating.avg)} size={15} />
                  <span style={{ font: "700 14px var(--font)", color: colors.ink }}>
                    {rating.count ? rating.avg.toFixed(1) : "—"}
                  </span>
                  <span style={{ font: "500 12px var(--font)", color: colors.inkMute }}>
                    · {rating.count} avis
                  </span>
                </div>
              </div>
            </div>

            {/* ---- Contenu des avis -------------------------------------- */}
            <div style={{ font: "700 15px var(--font)", color: colors.ink, margin: "20px 2px 12px" }}>
              Avis des clients
            </div>
            {rating.reviews.length === 0 ? (
              <div style={{ background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.05)", padding: "20px 16px", font: "500 13px var(--font)", color: colors.inkMute, textAlign: "center" }}>
                Aucun avis pour l'instant — vous pourrez noter votre serveur après le repas.
              </div>
            ) : (
              <div style={{ display: "flex", flexDirection: "column", gap: 11 }}>
                {rating.reviews.map((r) => (
                  <ReviewCard key={r.id} review={r} />
                ))}
              </div>
            )}
          </>
        )}
      </div>
    </div>
  );
}

function ReviewCard({ review: r }: { review: PublicServerReview }) {
  return (
    <div style={{ background: "#fff", borderRadius: 18, padding: "13px 15px", boxShadow: "0 6px 16px rgba(0,0,0,.05)" }}>
      <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
        <div style={{ width: 34, height: 34, borderRadius: "50%", overflow: "hidden", flex: "none", background: "color-mix(in srgb, var(--brand, #F4682E) 13%, #fff)", display: "flex", alignItems: "center", justifyContent: "center" }}>
          {r.avatar ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img loading="lazy" decoding="async" src={r.avatar} alt={r.author} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          ) : (
            <span style={{ font: "700 14px var(--font)", color: colors.brand }}>{r.author.charAt(0).toUpperCase()}</span>
          )}
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ font: "600 13px var(--font)", color: colors.ink }}>{r.author}</div>
          <div style={{ font: "500 11px var(--font)", color: colors.inkMute }}>{r.ago}</div>
        </div>
        <Stars value={r.rating} size={13} />
      </div>
      {/* Le TEXTE de l'avis, quand le client en a laissé un. */}
      {r.comment && (
        <div style={{ font: "400 12.5px/1.55 var(--font)", color: "#5d574f", marginTop: 9 }}>{r.comment}</div>
      )}
    </div>
  );
}

function Stars({ value, size }: { value: number; size: number }) {
  return (
    <span style={{ display: "inline-flex", gap: 2 }} aria-label={`${value} sur 5`}>
      {Array.from({ length: 5 }).map((_, i) => (
        <Icon key={i} name="star" size={size} color={i < value ? colors.star : "#E2DCD3"} />
      ))}
    </span>
  );
}
