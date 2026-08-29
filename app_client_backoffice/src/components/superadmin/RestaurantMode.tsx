"use client";

import { useState } from "react";
import QrCode from "@/components/admin/QrCode";
import SubmitButton from "@/components/ui/SubmitButton";
import { ensureRemoteTable, setRestaurantMenuOnly } from "@/lib/superadmin-actions";
import { tableQrUrl } from "@/lib/qr-config";

const ACCENT = "#8A4FBE";

/**
 * Type d'établissement, et QR « En ligne » — le couple qui fait vivre un
 * fast-food sur Guesto.
 *
 * COMMANDE À TABLE : le produit complet (panier, serveur, cuisine, paiement).
 * CARTE SEULE : le convive scanne, regarde la carte, commande au comptoir.
 * L'app perd son panier, son chat et son suivi de commande — rien n'est
 * supprimé en base, la bascule se refait dans l'autre sens quand on veut.
 *
 * Le QR de la table « En ligne » est ici parce qu'un établissement en carte
 * seule n'a personne au back-office pour le créer : il n'a pas de tables, mais
 * il lui faut un QR à coller sur sa vitrine.
 */
export default function RestaurantMode({
  id,
  name,
  menuOnly,
  remoteToken,
  logoUrl,
  color,
}: {
  id: string;
  name: string;
  menuOnly: boolean;
  remoteToken: string | null;
  logoUrl: string;
  color: string;
}) {
  const [open, setOpen] = useState(false);

  const chip = (actif: boolean): React.CSSProperties => ({
    padding: "4px 10px",
    borderRadius: 9,
    background: actif ? "#F5EEF9" : "#F5F3F1",
    color: actif ? ACCENT : "#9A9299",
    font: "700 10.5px var(--font)",
  });

  return (
    <div style={{ marginTop: 10 }}>
      <button
        type="button"
        onClick={() => setOpen((v) => !v)}
        style={{ display: "inline-flex", alignItems: "center", gap: 7, padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: ACCENT, font: "600 11.5px var(--font)" }}
      >
        {open ? "Masquer ▲" : "🍔 Type & QR en ligne ▾"}
        <span style={chip(menuOnly)}>{menuOnly ? "Carte seule" : "Commande à table"}</span>
      </button>

      {open && (
        <div style={{ marginTop: 10, padding: 14, borderRadius: 14, background: "#FAF8F6", border: "1px solid #ECE8E4" }}>
          <div style={{ font: "700 13px var(--font)", color: "#1A1520" }}>Type d&apos;établissement</div>
          <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
            En <b>carte seule</b>, l&apos;app du convive n&apos;affiche que le menu :
            panier, paiement, chat et suivi de commande disparaissent. Rien
            n&apos;est effacé — la bascule se refait dans l&apos;autre sens à tout
            moment, et le back-office reste ouvert à l&apos;owner pour tenir sa
            carte.
          </div>

          <form action={setRestaurantMenuOnly} style={{ marginTop: 11 }}>
            <input type="hidden" name="restaurantId" value={id} />
            <input type="hidden" name="menuOnly" value={menuOnly ? "false" : "true"} />
            <SubmitButton
              pendingLabel="Changement…"
              confirmTitle={menuOnly ? "Repasser en commande à table ?" : "Passer en carte seule ?"}
              confirm={
                menuOnly
                  ? `« ${name} » retrouvera le panier, le paiement et le suivi de commande dans l'app de ses clients.`
                  : `Les clients de « ${name} » ne pourront plus commander depuis l'app : ils verront la carte et commanderont au comptoir.`
              }
              confirmLabel={menuOnly ? "Commande à table" : "Carte seule"}
              style={{ height: 40, padding: "0 16px", borderRadius: 11, border: "none", background: ACCENT, color: "#fff", font: "700 12.5px var(--font)" }}
            >
              {menuOnly ? "Repasser en commande à table" : "Passer en carte seule (fast-food)"}
            </SubmitButton>
          </form>

          <div style={{ height: 1, background: "#ECE8E4", margin: "14px 0" }} />

          <div style={{ font: "700 13px var(--font)", color: "#1A1520" }}>QR « En ligne »</div>
          <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
            Le QR qui ouvre la carte sans être attablé — vitrine, comptoir,
            flyer, réseaux. C&apos;est aussi lui qui porte les QR par produit.
          </div>

          {remoteToken ? (
            <>
              <div style={{ marginTop: 12, maxWidth: 460 }}>
                <QrCode
                  value={tableQrUrl(remoteToken)}
                  downloadName={`qr-en-ligne-${name.toLowerCase().replace(/\s+/g, "-")}`}
                  title={name}
                  subtitle="En ligne"
                  restaurantLogo={logoUrl}
                  restaurantColor={color}
                />
              </div>
              <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 8, wordBreak: "break-all" }}>
                {tableQrUrl(remoteToken)}
              </div>
              <a
                href={`/superadmin/imprimer-qr-produits?restaurant=${id}`}
                target="_blank"
                style={{ display: "inline-flex", alignItems: "center", gap: 8, marginTop: 12, padding: "0 16px", height: 40, borderRadius: 11, border: "1px solid #E4DFDA", background: "#fff", color: "#1A1520", font: "600 12.5px var(--font)" }}
              >
                🖨️ Un QR par produit (planche à imprimer)
              </a>
            </>
          ) : (
            <form action={ensureRemoteTable} style={{ marginTop: 11 }}>
              <input type="hidden" name="restaurantId" value={id} />
              <SubmitButton
                pendingLabel="Création…"
                style={{ height: 40, padding: "0 16px", borderRadius: 11, border: "1px solid #E4DFDA", background: "#fff", color: "#1A1520", font: "600 12.5px var(--font)" }}
              >
                Créer la table « En ligne »
              </SubmitButton>
            </form>
          )}
        </div>
      )}
    </div>
  );
}
