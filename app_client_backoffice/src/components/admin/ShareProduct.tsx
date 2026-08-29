"use client";

import Link from "next/link";
import { useState } from "react";
import QrCode from "@/components/admin/QrCode";
import { colors } from "@/lib/theme";
import { copyText } from "@/lib/clipboard";
import { productQrUrl } from "@/lib/qr-config";

/**
 * Partager UN plat : lien, QR téléchargeable, partage natif.
 *
 * Le lien passe par la table « En ligne » (`/t/<jeton>?next=/produit/<slug>`)
 * et NON par `/produit/<slug>` en direct : c'est le passage par `/t/` qui pose
 * les cookies de contexte. Un lien direct ouvrirait la fiche sans savoir de
 * quel restaurant il s'agit, et retomberait sur le restaurant de repli — le
 * client verrait le plat d'une autre maison.
 *
 * De quoi publier un plat du jour sur Instagram, envoyer une suggestion par
 * WhatsApp, ou coller un QR sur un chevalet.
 */
export default function ShareProduct({
  remoteToken,
  productSlug,
  productName,
  restaurantName,
  restaurantLogo,
  restaurantColor,
}: {
  /** Jeton de la table « En ligne ». `null` = elle n'existe pas encore. */
  remoteToken: string | null;
  productSlug: string;
  productName: string;
  restaurantName: string;
  restaurantLogo: string;
  restaurantColor: string;
}) {
  const [open, setOpen] = useState(false);
  const [copied, setCopied] = useState(false);

  const url = remoteToken ? productQrUrl(remoteToken, productSlug) : "";

  const copy = async () => {
    if (await copyText(url)) {
      setCopied(true);
      setTimeout(() => setCopied(false), 2200);
    }
  };

  const share = async () => {
    if (!navigator.share) return copy();
    try {
      await navigator.share({ title: `${productName} — ${restaurantName}`, url });
    } catch {
      // Partage annulé par l'utilisateur — rien à faire.
    }
  };

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        title={`Partager « ${productName} » — lien, QR, réseaux`}
        aria-label={`Partager ${productName}`}
        style={{ width: 34, height: 34, borderRadius: "50%", border: "none", cursor: "pointer", padding: 0, background: "#fff", boxShadow: "0 4px 12px rgba(23,19,28,.18)", display: "flex", alignItems: "center", justifyContent: "center" }}
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2">
          <circle cx="18" cy="5" r="3" />
          <circle cx="6" cy="12" r="3" />
          <circle cx="18" cy="19" r="3" />
          <path d="M8.6 13.5l6.8 4M15.4 6.5l-6.8 4" />
        </svg>
      </button>

      {open && (
        <div
          onClick={() => setOpen(false)}
          style={{ position: "fixed", inset: 0, zIndex: 80, display: "flex", alignItems: "center", justifyContent: "center", background: "rgba(23,19,28,.32)", padding: 16 }}
        >
          <div
            onClick={(e) => e.stopPropagation()}
            className="noscroll"
            style={{ width: 620, maxWidth: "92vw", maxHeight: "90dvh", overflowY: "auto", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, fontFamily: "var(--font)" }}
          >
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12 }}>
              <div style={{ font: "700 19px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                Partager « {productName} »
              </div>
              <button
                type="button"
                onClick={() => setOpen(false)}
                aria-label="Fermer"
                style={{ width: 32, height: 32, borderRadius: 10, border: "none", cursor: "pointer", background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}
              >
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
              </button>
            </div>

            {!remoteToken ? (
              <div style={{ marginTop: 16, padding: "16px 18px", borderRadius: 14, background: "#FDF0E3", font: "500 12.5px/1.7 var(--font)", color: "#8A5A1F", textAlign: "left" }}>
                Il faut d&apos;abord créer le <b>lien en ligne</b> de votre
                établissement : c&apos;est lui qui porte les liens de plats.
                Rendez-vous dans <b>Tables → Partager le menu</b>, puis revenez
                ici.
                <div style={{ marginTop: 12 }}>
                  <Link href="/admin/tables" style={{ display: "inline-flex", alignItems: "center", height: 40, padding: "0 16px", borderRadius: 11, background: colors.brand, color: "#fff", font: "700 12.5px var(--font)" }}>
                    Aller aux tables
                  </Link>
                </div>
              </div>
            ) : (
              <>
                <div style={{ font: "400 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 8, textAlign: "left" }}>
                  Ce lien ouvre <b style={{ color: "#5C5560" }}>la fiche de ce plat</b> dans
                  l&apos;app, avec sa photo, sa description et ses ingrédients — le
                  client peut commander dans la foulée. À publier sur vos réseaux,
                  ou à imprimer en QR sur un chevalet.
                </div>

                <div style={{ padding: 18, borderRadius: 18, border: "1.5px solid #ECE8E4", marginTop: 18 }}>
                  <QrCode
                    value={url}
                    downloadName={`qr-${productSlug}`}
                    title={restaurantName}
                    subtitle={productName}
                    restaurantLogo={restaurantLogo}
                    restaurantColor={restaurantColor}
                  />
                </div>

                <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 14, wordBreak: "break-all", textAlign: "left" }}>
                  {url}
                </div>

                <div style={{ display: "flex", gap: 10, marginTop: 16 }}>
                  <button
                    type="button"
                    onClick={copy}
                    style={{ flex: 1, height: 46, borderRadius: 13, border: "1px solid #E4DFDA", cursor: "pointer", background: copied ? "#E7F6EC" : "#fff", color: copied ? colors.success : "#5C5560", font: "600 13px var(--font)" }}
                  >
                    {copied ? "Lien copié ✓" : "Copier le lien"}
                  </button>
                  <button
                    type="button"
                    onClick={share}
                    style={{ flex: 1, height: 46, borderRadius: 13, border: "none", cursor: "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)" }}
                  >
                    Partager…
                  </button>
                </div>
              </>
            )}
          </div>
        </div>
      )}
    </>
  );
}
