"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition, type ReactNode } from "react";
import { colors } from "@/lib/theme";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import StarRow from "@/components/ui/StarRow";
import { submitRating } from "@/lib/rating-actions";

type Dish = { name: string; image: string };

export default function RatingView({
  dishes,
  orderId = null,
  orderNumber = null,
  restaurantName = "",
  googleMapsUrl = null,
  instagramUrl = null,
  facebookUrl = null,
}: {
  dishes: Dish[];
  orderId?: string | null;
  orderNumber?: number | null;
  restaurantName?: string;
  /** Renseignés par l'équipe Guesto (superadmin) — masqués si absents. */
  googleMapsUrl?: string | null;
  instagramUrl?: string | null;
  facebookUrl?: string | null;
}) {
  const router = useRouter();
  const [restaurant, setRestaurant] = useState(5);
  const [service, setService] = useState(5);
  const [dishRatings, setDishRatings] = useState<number[]>(dishes.map(() => 5));
  const [comment, setComment] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [hint, setHint] = useState(true);
  const [saving, startSaving] = useTransition();

  const setDish = (idx: number, v: number) =>
    setDishRatings((rs) => rs.map((r, i) => (i === idx ? v : r)));

  const handleSubmit = () => {
    setError(null);
    startSaving(async () => {
      // Note restaurant → restaurant ; note service → serveur de la commande.
      const res = await submitRating(restaurant, service, comment, orderId);
      if (res.error) setError(res.error);
      else router.push("/points");
    });
  };

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", paddingBottom: 104 }}>
        <StatusBar />

        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Noter ma visite</span>
          <div style={{ width: 40 }} />
        </div>

        {/* success */}
        <div style={{ textAlign: "center", padding: "14px 24px 0" }}>
          <div style={{ width: 74, height: 74, borderRadius: "50%", background: "#1F8A5B", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto", boxShadow: "0 10px 24px rgba(31,138,91,.35)" }}>
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round">
              <path d="M5 12.5l4.5 4.5L19 7" />
            </svg>
          </div>
          <div style={{ font: "700 19px var(--font)", color: colors.ink, marginTop: 14 }}>Merci de votre visite !</div>
          <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>
            {orderNumber ? `Commande #${orderNumber} · ` : ""}Comment s&apos;est passé votre repas ?
          </div>
        </div>

        <div style={{ padding: "22px 24px 0" }}>
          {hint && (
            <div style={{ position: "relative", display: "flex", alignItems: "center", gap: 10, background: "#FFF6DF", borderRadius: 14, padding: "12px 42px 12px 14px", marginBottom: 16 }}>
              <span style={{ fontSize: 20 }}>🎁</span>
              <span style={{ font: "600 13px var(--font)", color: colors.ink }}>Notez le produit pour gagner 20 points</span>
              <button
                type="button"
                onClick={() => setHint(false)}
                aria-label="Masquer"
                style={{ position: "absolute", right: 10, top: 10, width: 24, height: 24, borderRadius: "50%", background: "rgba(0,0,0,.06)", color: colors.inkMute, font: "600 13px var(--font)", lineHeight: 0, display: "flex", alignItems: "center", justifyContent: "center" }}
              >
                ✕
              </button>
            </div>
          )}
          <RateCard label="Restaurant" value={restaurant} onChange={setRestaurant} />
          <RateCard label="Service" value={service} onChange={setService} mb={20} />

          <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", marginBottom: 12 }}>
            <span style={{ font: "700 16px var(--font)", color: colors.ink }}>Vos plats</span>
            <span style={{ font: "400 12px var(--font)", color: colors.inkMute }}>Notez chaque plat</span>
          </div>

          {dishes.map((d, i) => (
            <div key={d.name} style={{ display: "flex", alignItems: "center", gap: 13, background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "11px 14px", marginBottom: 12 }}>
              <div style={{ width: 46, height: 46, borderRadius: 12, overflow: "hidden", flex: "none" }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img loading="lazy" decoding="async" src={d.image} alt={d.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ font: "600 14px var(--font)", color: colors.ink }}>{d.name}</div>
                <div style={{ marginTop: 6 }}>
                  <StarRow value={dishRatings[i]} onChange={(v) => setDish(i, v)} size={18} gap={4} />
                </div>
              </div>
            </div>
          ))}

          <textarea
            value={comment}
            onChange={(e) => setComment(e.target.value)}
            placeholder="Partagez votre avis sur votre visite..."
            style={{ width: "100%", background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "14px 16px", font: "400 13px var(--font)", color: colors.ink, minHeight: 74, marginTop: 8, border: "none", outline: "none", resize: "none" }}
          />

          {error && (
            <div style={{ marginTop: 12, padding: "11px 14px", borderRadius: 12, background: "#FDECEC", font: "500 13px var(--font)", color: colors.danger }}>
              {error}
            </div>
          )}

          {/* ---- Prolonger l'avis en public -----------------------------
              L'avis ci-dessus reste interne à Guesto. Juste après un repas,
              le client est au maximum de sa bonne volonté : c'est le seul
              moment où lui demander un avis Google (référencement local) ou
              un abonnement Instagram a une chance d'aboutir.
              `noopener` : ces liens sortent vers un site tiers. */}
          {(googleMapsUrl || instagramUrl || facebookUrl) && (
            <div style={{ marginTop: 22 }}>
              <div style={{ font: "700 15px var(--font)", color: colors.ink }}>
                Un dernier geste ?
              </div>
              <div style={{ font: "400 12px/1.5 var(--font)", color: colors.inkMute, marginTop: 3 }}>
                Votre avis public aide vraiment {restaurantName || "le restaurant"}.
              </div>

              <div style={{ display: "flex", flexDirection: "column", gap: 10, marginTop: 12 }}>
                {googleMapsUrl && (
                  <SocialLink
                    href={googleMapsUrl}
                    bg="#fff"
                    color={colors.ink}
                    border="#EDEAE6"
                    label="Nous noter sur Google"
                    sub="30 secondes, ça change tout"
                    icon={
                      <svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true">
                        <path fill="#4285F4" d="M21.6 12.2c0-.7-.06-1.3-.18-1.9H12v3.6h5.4a4.6 4.6 0 0 1-2 3v2.5h3.2c1.9-1.7 3-4.3 3-7.2Z" />
                        <path fill="#34A853" d="M12 22c2.7 0 5-.9 6.6-2.4l-3.2-2.5c-.9.6-2 1-3.4 1-2.6 0-4.8-1.7-5.6-4.1H3.1v2.6A10 10 0 0 0 12 22Z" />
                        <path fill="#FBBC05" d="M6.4 14c-.2-.6-.3-1.3-.3-2s.1-1.4.3-2V7.4H3.1a10 10 0 0 0 0 9.2L6.4 14Z" />
                        <path fill="#EA4335" d="M12 5.9c1.5 0 2.8.5 3.8 1.5l2.8-2.8A10 10 0 0 0 3.1 7.4L6.4 10c.8-2.4 3-4.1 5.6-4.1Z" />
                      </svg>
                    }
                  />
                )}
                {instagramUrl && (
                  <SocialLink
                    href={instagramUrl}
                    bg="linear-gradient(135deg,#F58529,#DD2A7B 55%,#8134AF)"
                    color="#fff"
                    border="transparent"
                    label="Nous suivre sur Instagram"
                    sub="Les nouveautés et les offres en avant-première"
                    icon={
                      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.9" aria-hidden="true">
                        <rect x="3" y="3" width="18" height="18" rx="5.5" />
                        <circle cx="12" cy="12" r="4" />
                        <circle cx="17.4" cy="6.6" r="1.1" fill="#fff" stroke="none" />
                      </svg>
                    }
                  />
                )}
                {facebookUrl && (
                  <SocialLink
                    href={facebookUrl}
                    bg="#1877F2"
                    color="#fff"
                    border="transparent"
                    label="Nous suivre sur Facebook"
                    sub="Actualités, événements et promotions"
                    icon={
                      <svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true">
                        <path fill="#fff" d="M13.4 21v-8.2h2.8l.4-3.2h-3.2V7.5c0-.9.3-1.6 1.6-1.6h1.7V3.1c-.3 0-1.3-.1-2.5-.1-2.5 0-4.1 1.5-4.1 4.2v2.4H7.3v3.2h2.8V21h3.3Z" />
                      </svg>
                    }
                  />
                )}
              </div>
            </div>
          )}
        </div>
      </div>

      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 30px" }}>
        <button
          onClick={handleSubmit}
          disabled={saving}
          style={{ width: "100%", height: 58, borderRadius: 30, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)", opacity: saving ? 0.7 : 1 }}
        >
          {saving ? "Envoi…" : "Envoyer mon avis"}
        </button>
      </div>
    </div>
  );
}

/** Lien sortant vers une plateforme publique (Google, Instagram). */
function SocialLink({
  href,
  bg,
  color,
  border,
  label,
  sub,
  icon,
}: {
  href: string;
  bg: string;
  color: string;
  border: string;
  label: string;
  sub: string;
  icon: ReactNode;
}) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      style={{
        display: "flex",
        alignItems: "center",
        gap: 12,
        background: bg,
        border: `1.5px solid ${border}`,
        borderRadius: 16,
        padding: "13px 15px",
        boxShadow: "0 6px 16px rgba(0,0,0,.06)",
        textDecoration: "none",
      }}
    >
      <span style={{ display: "flex", flex: "none" }}>{icon}</span>
      <span style={{ flex: 1, minWidth: 0 }}>
        <span style={{ display: "block", font: "700 13px var(--font)", color }}>{label}</span>
        <span style={{ display: "block", font: "400 11px var(--font)", color, opacity: 0.72, marginTop: 1 }}>{sub}</span>
      </span>
      <span style={{ font: "700 15px var(--font)", color, opacity: 0.6 }}>›</span>
    </a>
  );
}

function RateCard({ label, value, onChange, mb = 12 }: { label: string; value: number; onChange: (v: number) => void; mb?: number }) {
  return (
    <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "15px 16px", marginBottom: mb }}>
      <span style={{ font: "600 14px var(--font)", color: colors.ink }}>{label}</span>
      <StarRow value={value} onChange={onChange} />
    </div>
  );
}
