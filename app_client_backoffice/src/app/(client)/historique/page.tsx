import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { getCurrentUser } from "@/data/restaurant";
import { getVisitHistory } from "@/data/loyalty";

/** Historique complet des visites (commandes servies et payées) du client. */
export default async function HistoryPage() {
  const [currentUser, history] = await Promise.all([getCurrentUser(), getVisitHistory()]);

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)" }}>
      <StatusBar />

      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <Link href="/profil" aria-label="Retour au profil" style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
          <Icon name="chevronLeft" size={20} color="#1a1a1a" strokeWidth={2} />
        </Link>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Historique</span>
        {/* espace symétrique au bouton retour pour garder le titre centré */}
        <div style={{ width: 44 }} />
      </div>

      <div className="noscroll" style={{ position: "absolute", top: 96, left: 0, right: 0, bottom: 0, overflowY: "auto", padding: "20px 24px 96px" }}>
        {history.length > 0 ? (
          history.map((h, i) => (
            <div key={h.orderId} style={{ display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: 11, marginBottom: i < history.length - 1 ? 12 : 0 }}>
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
                  <div style={{ font: "600 12px var(--font)", color: "#1F8A5B", marginTop: 2 }}>+{h.pts} pts</div>
                ) : (
                  <div style={{ font: "600 12px var(--font)", color: colors.brand, marginTop: 2 }}>Servie · à payer</div>
                )}
              </div>
            </div>
          ))
        ) : (
          <div style={{ textAlign: "center", padding: "60px 20px" }}>
            <div
              style={{
                width: 88,
                height: 88,
                borderRadius: "50%",
                background: "#fff",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                margin: "0 auto 20px",
                boxShadow: "0 8px 22px rgba(0,0,0,.08)",
              }}
            >
              <Icon name="clock" size={38} color={colors.brand} />
            </div>
            <div style={{ font: "700 18px var(--font)", color: colors.ink, marginBottom: 8 }}>
              {currentUser.isGuest ? "Retrouvez vos visites ici" : "Aucune visite pour le moment"}
            </div>
            <div style={{ font: "400 14px var(--font)", color: colors.inkMute, marginBottom: 24, lineHeight: 1.5 }}>
              {currentUser.isGuest
                ? "Connectez-vous avec Google pour retrouver vos visites et vos points."
                : "Votre première commande apparaîtra ici."}
            </div>
            <Link
              href={currentUser.isGuest ? "/connexion" : "/menu"}
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: 8,
                height: 50,
                padding: "0 26px",
                borderRadius: 25,
                background: colors.brand,
                color: "#fff",
                font: "600 15px var(--font)",
                boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 32%, transparent)",
              }}
            >
              {currentUser.isGuest ? "Se connecter" : "Découvrir le menu"}
            </Link>
          </div>
        )}
      </div>

      <BottomNav />
    </div>
  );
}
