import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { getRestaurant, getCurrentUser } from "@/data/restaurant";
import { getVisitHistory } from "@/data/loyalty";
import { loyaltyTier } from "@/lib/loyalty";
import { clientLogout } from "@/lib/client-auth-actions";
import ProfileIdentity from "@/components/profile/ProfileIdentity";
import Icon from "@/components/ui/Icon";

export default async function ProfilePage() {
  const [restaurant, currentUser, history] = await Promise.all([
    getRestaurant(),
    getCurrentUser(),
    getVisitHistory(),
  ]);

  const tier = loyaltyTier(currentUser.points);
  const visits = history.slice(0, 4);

  return (
    <div style={{ position: "absolute", inset: 0, background: "transparent" }}>
      <StatusBar />

      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <Link href="/menu" aria-label="Retour au menu" style={{ width: 44, height: 44, borderRadius: 13, display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.logo} alt={restaurant.name} style={{ width: "100%", height: "100%", objectFit: "contain" }} />
        </Link>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Profil</span>
        {/* espace symétrique au logo pour garder le titre centré */}
        <div style={{ width: 44 }} />
      </div>

      <div className="noscroll" style={{ position: "absolute", top: 96, left: 0, right: 0, bottom: 0, overflowY: "auto", padding: "0 0 96px" }}>
        {/* identity — nom + photo éditables au tap */}
        <ProfileIdentity name={currentUser.name} email={currentUser.email} avatar={currentUser.avatar} />

        <div style={{ textAlign: "center", padding: "0 24px" }}>
          {currentUser.isGuest ? (
            <Link href="/connexion" style={{ display: "inline-block", marginTop: 14, height: 40, lineHeight: "37px", padding: "0 28px", border: `1.5px solid ${colors.brand}`, borderRadius: 22, background: colors.brand, color: "#fff", font: "600 13px var(--font)" }}>
              Se connecter
            </Link>
          ) : (
            <form action={clientLogout} style={{ marginTop: 14 }}>
              <button type="submit" style={{ height: 40, padding: "0 28px", border: `1.5px solid ${colors.brand}`, borderRadius: 22, background: "#fff", color: colors.brand, font: "600 13px var(--font)" }}>
                Se déconnecter
              </button>
            </form>
          )}
        </div>

        <div style={{ padding: "18px 24px 0" }}>
          {/* rewards */}
          <Link href="/points" style={{ display: "block", background: `linear-gradient(120deg, ${colors.brand} 0%, ${colors.brand2} 100%)`, borderRadius: 22, padding: "18px 20px", color: "#fff", boxShadow: "0 12px 26px rgba(23,19,28,.12)", position: "relative", overflow: "hidden" }}>
            <div style={{ position: "absolute", right: -26, top: -26, width: 120, height: 120, borderRadius: "50%", background: "rgba(255,255,255,.10)" }} />
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", position: "relative" }}>
              <span style={{ font: "500 13px var(--font)", opacity: 0.92 }}>Canari Rewards</span>
              <span style={{ font: "600 11px var(--font)", background: "rgba(255,255,255,.22)", padding: "5px 11px", borderRadius: 20 }}>Membre {tier.name}</span>
            </div>
            {/* Programme de fidélité en préparation — pas de solde affiché. */}
            <div style={{ font: "800 28px var(--font)", marginTop: 10, lineHeight: 1, position: "relative" }}>
              Coming soon 🚀
            </div>
            <div style={{ font: "400 12px var(--font)", marginTop: 9, opacity: 0.95, position: "relative" }}>
              Le programme de points arrive très bientôt.
            </div>
          </Link>

          {/* jeux — section en préparation : carte visible mais NON cliquable
              (la route /jeux redirige de toute façon vers le menu). */}
          <div
            style={{ display: "flex", alignItems: "center", gap: 14, marginTop: 14, background: "#17131C", borderRadius: 20, padding: "16px 18px", color: "#fff", boxShadow: "0 12px 28px rgba(23,19,28,.25)", position: "relative", overflow: "hidden", opacity: 0.75 }}
          >
            {/* anneau discret, un seul accent — cohérent avec l'écran des jeux */}
            <div aria-hidden style={{ position: "absolute", right: -26, top: "50%", transform: "translateY(-50%)", width: 92, height: 92, borderRadius: "50%", background: "conic-gradient(rgba(255,255,255,.14) 0 90deg, rgba(255,255,255,.05) 90deg 200deg, rgba(255,255,255,.09) 200deg 300deg, #F4682E 300deg 360deg)" }} />
            <div aria-hidden style={{ position: "absolute", right: -6, top: "50%", transform: "translateY(-50%)", width: 56, height: 56, borderRadius: "50%", background: "#17131C" }} />
            <div style={{ width: 46, height: 46, borderRadius: 14, background: "rgba(255,255,255,.10)", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
                <rect x="4.5" y="4.5" width="15" height="15" rx="3.5" />
                <path d="M8.5 8.5h.01M15.5 8.5h.01M12 12h.01M8.5 15.5h.01M15.5 15.5h.01" />
              </svg>
            </div>
            <div style={{ position: "relative", flex: 1 }}>
              <div style={{ font: "700 16px var(--font)" }}>Jouer &amp; Gagner</div>
              <div style={{ font: "400 12px var(--font)", opacity: 0.75, marginTop: 2 }}>Points à gagner — bientôt disponible</div>
            </div>
            <span style={{ position: "relative", padding: "5px 11px", borderRadius: 999, background: "rgba(255,255,255,.16)", font: "700 10px var(--font)", letterSpacing: ".07em" }}>
              BIENTÔT
            </span>
          </div>

          {/* visit history */}
          {/* MES FAVORIS — c'est ici qu'on les retrouve depuis que la barre du
              bas a disparu. Placés avant l'historique : on revient chercher un
              plat qu'on a aimé plus souvent qu'une commande passée. */}
          <Link
            href="/favoris"
            style={{ display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "14px 16px", marginTop: 24 }}
          >
            <span style={{ width: 44, height: 44, borderRadius: 14, flex: "none", background: "color-mix(in srgb, var(--brand, #F4682E) 12%, #fff)", display: "flex", alignItems: "center", justifyContent: "center" }}>
              <Icon name="heart" size={21} color={colors.brand} strokeWidth={1.9} />
            </span>
            <span style={{ flex: 1, minWidth: 0 }}>
              <span style={{ display: "block", font: "700 15px var(--font)", color: colors.ink }}>Mes favoris</span>
              <span style={{ display: "block", font: "400 12.5px var(--font)", color: colors.inkMute, marginTop: 2 }}>
                Les plats que vous avez aimés
              </span>
            </span>
            <Icon name="chevronRight" size={18} color={colors.inkMute} strokeWidth={2} />
          </Link>

          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", margin: "24px 0 14px" }}>
            <span style={{ font: "700 17px var(--font)", color: colors.ink }}>Historique des achats</span>
            <Link href="/historique" style={{ font: "500 13px var(--font)", color: colors.brand }}>
              Voir tout
            </Link>
          </div>

          {history.length === 0 && (
            <div style={{ background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: 18, font: "500 13px var(--font)", color: colors.inkMute, textAlign: "center" }}>
              {currentUser.isGuest
                ? "Connectez-vous avec Google pour retrouver vos achats et vos points."
                : "Aucun achat pour le moment — votre première commande apparaîtra ici."}
            </div>
          )}
          {visits.map((h, i) => (
            <div key={h.orderId} style={{ display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: 11, marginBottom: i < visits.length - 1 ? 12 : 0 }}>
              <div style={{ width: 52, height: 52, borderRadius: 14, overflow: "hidden", flex: "none" }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img loading="lazy" decoding="async" src={h.image} alt={h.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ font: "600 14px var(--font)", color: colors.ink }}>{h.name}</div>
                <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{h.date}</div>
              </div>
              <div style={{ textAlign: "right" }}>
                <div style={{ font: "700 13px var(--font)", color: colors.ink }}>{price(h.total)}</div>
                {h.status === "paid" ? (
                  <div style={{ font: "600 12px var(--font)", color: "#1F8A5B", marginTop: 2 }}>Payée ✓</div>
                ) : (
                  <div style={{ font: "600 12px var(--font)", color: colors.brand, marginTop: 2 }}>Prête · à payer</div>
                )}
              </div>
            </div>
          ))}
        </div>
      </div>

    </div>
  );
}
