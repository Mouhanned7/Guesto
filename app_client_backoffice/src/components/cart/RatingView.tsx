"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";
import { colors } from "@/lib/theme";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import StarRow from "@/components/ui/StarRow";
import SocialLinks from "@/components/ui/SocialLinks";
import { submitRating } from "@/lib/rating-actions";

type Dish = { name: string; image: string };

/** Qualificatif sous les grandes étoiles (0 = invite, 1-5 = ressenti). */
const MOOD = [
  "Touchez les étoiles pour noter",
  "Décevant",
  "Moyen",
  "Bien",
  "Très bien",
  "Exceptionnel !",
] as const;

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
  // Étoiles VIDES par défaut : une note doit être un choix du client, pas un
  // 5/5 prérempli qu'il valide sans y penser.
  const [restaurant, setRestaurant] = useState(0);
  const [service, setService] = useState(0);
  const [ambiance, setAmbiance] = useState(0);
  const [dishRatings, setDishRatings] = useState<number[]>(dishes.map(() => 0));
  const [comment, setComment] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [saving, startSaving] = useTransition();

  const setDish = (idx: number, v: number) =>
    setDishRatings((rs) => rs.map((r, i) => (i === idx ? v : r)));

  const handleSubmit = () => {
    setError(null);
    // La base refuse une note hors 1-5 : on guide plutôt que d'échouer.
    if (restaurant < 1 || service < 1) {
      setError("Choisissez vos étoiles (restaurant et service) avant d'envoyer.");
      return;
    }
    startSaving(async () => {
      // Note restaurant → restaurant ; service → serveur ; ambiance → salle.
      const res = await submitRating(restaurant, service, comment, orderId, ambiance);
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
          {/* ---- Liens publics EN PREMIER ------------------------------
              Juste après le paiement, le client est au maximum de sa bonne
              volonté : Google Maps / Instagram / Facebook AVANT la note
              interne. `noopener` : liens sortants (dans SocialLinks). */}
          {(googleMapsUrl || instagramUrl || facebookUrl) && (
            <div style={{ marginBottom: 18 }}>
              <div style={{ font: "700 15px var(--font)", color: colors.ink }}>Un dernier geste ?</div>
              <div style={{ font: "400 12px/1.5 var(--font)", color: colors.inkMute, margin: "3px 0 12px" }}>
                Votre avis public aide vraiment {restaurantName || "le restaurant"}.
              </div>
              <SocialLinks
                googleMapsUrl={googleMapsUrl}
                instagramUrl={instagramUrl}
                facebookUrl={facebookUrl}
              />
            </div>
          )}

          {/* Restaurant D'ABORD — bloc principal, grandes étoiles centrées et
              qualificatif (façon avis Google), puis Service et Ambiance. */}
          <div style={{ background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "20px 16px 16px", marginBottom: 12, textAlign: "center" }}>
            <div style={{ font: "700 15px var(--font)", color: colors.ink }}>Restaurant</div>
            <div style={{ display: "flex", justifyContent: "center", marginTop: 12 }}>
              <StarRow value={restaurant} onChange={setRestaurant} size={34} gap={10} />
            </div>
            <div style={{ font: "600 13px var(--font)", color: restaurant ? colors.brand : colors.inkMute, marginTop: 10, minHeight: 18 }}>
              {MOOD[restaurant]}
            </div>
          </div>
          <RateCard label="Service" value={service} onChange={setService} />
          <RateCard label="Ambiance" value={ambiance} onChange={setAmbiance} mb={20} />

          <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", marginBottom: 12 }}>
            <span style={{ font: "700 16px var(--font)", color: colors.ink }}>Vos plats</span>
            <span style={{ font: "400 12px var(--font)", color: colors.inkMute }}>Notez chaque plat</span>
          </div>

          {dishes.map((d, i) => (
            <div key={`${d.name}-${i}`} style={{ display: "flex", alignItems: "center", gap: 13, background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "11px 14px", marginBottom: 12 }}>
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

        </div>
      </div>

      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 30px" }}>
        <button
          onClick={handleSubmit}
          disabled={saving || restaurant === 0 || service === 0}
          style={{ width: "100%", height: 58, borderRadius: 30, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)", opacity: saving || restaurant === 0 || service === 0 ? 0.55 : 1 }}
        >
          {saving ? "Envoi…" : restaurant === 0 || service === 0 ? "Choisissez vos étoiles" : "Envoyer mon avis"}
        </button>
      </div>
    </div>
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
