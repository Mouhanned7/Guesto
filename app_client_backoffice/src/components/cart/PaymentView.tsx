"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition, type ReactNode } from "react";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import { recordPayment, type PaymentProvider } from "@/lib/payment-actions";
import AccountPromptModal from "@/components/cart/AccountPromptModal";
import ReviewModal from "@/components/cart/ReviewModal";

type Method = {
  id: PaymentProvider;
  title: string;
  sub: string;
  iconBg: string;
  icon: ReactNode;
  disabled?: boolean;
};

type ReviewLine = { slug: string; name: string; image: string };

export default function PaymentView({
  total = 0,
  itemCount = 0,
  table = "",
  points = 0,
  isGuest = true,
  orderId = null,
  lines = [],
}: {
  total?: number;
  itemCount?: number;
  table?: string;
  points?: number;
  isGuest?: boolean;
  orderId?: string | null;
  lines?: ReviewLine[];
}) {
  const router = useRouter();
  const [selected, setSelected] = useState<PaymentProvider>("cash");
  const [error, setError] = useState<string | null>(null);
  const [paying, startPaying] = useTransition();
  const [showLogin, setShowLogin] = useState(false);
  const [showReview, setShowReview] = useState(false);

  // 1 point = 0,01 TND → points nécessaires pour couvrir le total.
  const neededPoints = Math.round(total * 100);
  const pointsDisabled = isGuest || points < neededPoints;

  const METHODS: Method[] = [
    {
      id: "points",
      title: "Avec mes points",
      sub: isGuest
        ? "Connectez-vous pour utiliser vos points"
        : points < neededPoints
          ? `Solde insuffisant : ${points.toLocaleString("fr-FR")} pts (requis ${neededPoints.toLocaleString("fr-FR")})`
          : `Solde : ${points.toLocaleString("fr-FR")} pts • coût ${neededPoints.toLocaleString("fr-FR")} pts`,
      iconBg: "#FFF6DF",
      icon: <Icon name="star" size={22} color={colors.star} />,
      // Invité : cliquable (→ pop-up connexion). Connecté sans solde : désactivé.
      disabled: !isGuest && points < neededPoints,
    },
    {
      id: "cash",
      title: "Espèces",
      sub: "Payer au comptoir",
      iconBg: "color-mix(in srgb, var(--brand, #F4682E) 12%, #fff)",
      icon: (
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" strokeWidth="1.8" style={{ stroke: colors.brand }}>
          <rect x="2" y="6" width="20" height="12" rx="2" />
          <circle cx="12" cy="12" r="2.6" />
        </svg>
      ),
    },
  ];

  const handlePay = () => {
    // Invité qui choisit « points » → pop-up de création de compte.
    if (selected === "points" && isGuest) {
      setShowLogin(true);
      return;
    }
    setError(null);
    startPaying(async () => {
      const res = await recordPayment(selected, total);
      if (res.error) setError(res.error);
      else setShowReview(true); // avis en pop-up sur cette même page
    });
  };

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)" }}>
      <StatusBar />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton size={40} />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Paiement</span>
        <div style={{ width: 40 }} />
      </div>

      {/* total card */}
      <div style={{ margin: "20px 24px 0", background: "#fff", borderRadius: 20, boxShadow: "0 8px 20px rgba(0,0,0,.07)", padding: "16px 18px", display: "flex", alignItems: "center", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Total à payer</div>
          <div style={{ font: "800 26px var(--font)", color: colors.brand, marginTop: 2 }}>{price(total)}</div>
          <div style={{ font: "600 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>
            soit {neededPoints.toLocaleString("fr-FR")} points
          </div>
        </div>
        <div style={{ textAlign: "right" }}>
          <div style={{ font: "400 12px var(--font)", color: colors.inkMute }}>{itemCount} article{itemCount > 1 ? "s" : ""}</div>
          <div style={{ font: "600 13px var(--font)", color: colors.ink, marginTop: 2 }}>Table {table.replace(/^T/i, "")}</div>
        </div>
      </div>

      {/* methods */}
      <div style={{ padding: "24px 24px 0" }}>
        <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 14 }}>Choisir un moyen de paiement</div>
        {METHODS.map((m) => {
          const on = selected === m.id;
          return (
            <button
              key={m.id}
              onClick={() => {
                if (m.disabled) return;
                if (m.id === "points" && isGuest) {
                  setShowLogin(true);
                  return;
                }
                setSelected(m.id);
              }}
              disabled={m.disabled}
              style={{ width: "100%", display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 18, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: 14, marginBottom: 12, border: `2px solid ${on ? colors.brand : "transparent"}`, textAlign: "left", opacity: m.disabled ? 0.55 : 1 }}
            >
              <div style={{ width: 46, height: 46, borderRadius: 13, background: m.iconBg, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
                {m.icon}
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ font: "600 15px var(--font)", color: colors.ink }}>{m.title}</div>
                <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{m.sub}</div>
              </div>
              <div style={{ width: 22, height: 22, borderRadius: "50%", border: `2px solid ${on ? colors.brand : "#d8d8d8"}`, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
                {on && <div style={{ width: 11, height: 11, borderRadius: "50%", background: colors.brand }} />}
              </div>
            </button>
          );
        })}

        {error && (
          <div style={{ marginTop: 4, padding: "11px 14px", borderRadius: 12, background: "#FDECEC", font: "500 13px var(--font)", color: colors.danger }}>
            {error}
          </div>
        )}
      </div>

      {/* confirm */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 30px" }}>
        <button
          onClick={handlePay}
          disabled={paying || total <= 0}
          style={{ width: "100%", height: 58, borderRadius: 30, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)", opacity: paying || total <= 0 ? 0.6 : 1 }}
        >
          {paying ? "Traitement…" : `Payer • ${price(total)}`}
        </button>
      </div>

      {showLogin && (
        <AccountPromptModal
          title="Créez un compte"
          message="Le paiement avec vos points de fidélité est réservé aux membres. Créez un compte gratuit pour cumuler et dépenser vos points."
          onClose={() => setShowLogin(false)}
        />
      )}

      {showReview && (
        <ReviewModal
          products={lines}
          orderId={orderId}
          onClose={() => router.push("/menu")}
          onDone={(pts) => router.push(`/menu?avis=1&pts=${pts}`)}
        />
      )}
    </div>
  );
}
