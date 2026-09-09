"use client";

import { useMemo, useState } from "react";
import { QRCodeSVG } from "qrcode.react";
import type { CartLine } from "@/data/cart";
import { colors } from "@/lib/theme";

/**
 * LE PASSE-PLAT — la commande franchit la table par un QR code.
 *
 * Le convive compose sur son téléphone, appuie sur « Montrer au serveur », et
 * un QR s'affiche. Le serveur le scanne depuis son application : la commande
 * apparaît, il la valide, elle part en cuisine.
 *
 * ── Le cas qui justifie tout ça ────────────────────────────────────────────
 * Ce n'est pas le convive qui répugne à envoyer lui-même. C'est **le
 * restaurant coupé du réseau, le convive en 4G** : il charge très bien l'app
 * depuis le cloud et compose sa commande, mais celle-ci ne peut pas atteindre
 * une cuisine hors ligne. L'écran, lui, passe toujours — aucun réseau commun
 * n'est nécessaire.
 *
 * C'est aussi le seul chemin quand le téléphone du convive a du réseau et pas
 * la salle, ou l'inverse.
 *
 * ── ⚠️ CE QUE LE QR NE CONTIENT PAS : DES PRIX ────────────────────────────
 * Uniquement des RÉFÉRENCES de produits (le slug). Le prix est relu en base au
 * moment où le serveur valide — c'est l'invariant déjà en vigueur pour les
 * suppléments (`prixFacture`). Un QR forgé à la main ne peut donc pas offrir
 * un plat : au pire il demande des produits réels, que le serveur voit à
 * l'écran avant de confirmer.
 *
 * ── La taille ──────────────────────────────────────────────────────────────
 * Un QR porte ~2 900 octets en correction « L ». Dix lignes avec consignes
 * tiennent autour de 600. Au-delà d'environ 25 lignes, on prévient plutôt que
 * d'afficher un QR trop dense pour être lu à travers une vitre de téléphone
 * sale, dans une salle sombre — le vrai point de friction.
 *
 * Pas de compression : gzip + base64 alourdirait le décodage côté Flutter pour
 * un gain inutile à cette taille.
 */

/** Au-delà, le motif devient trop fin pour un scan fiable en salle. */
const OCTETS_MAX = 2200;

export default function PassePlatQr({
  lignes,
  tableLabel,
  note,
  convive,
}: {
  lignes: CartLine[];
  /** Numéro de table sans le « T » — tel que le client le voit. */
  tableLabel: string;
  /** Commentaire de commande. */
  note: string;
  /** Nom du convive, s'il s'est présenté. */
  convive?: string;
}) {
  const [ouvert, setOuvert] = useState(false);

  const { charge, octets, refusees } = useMemo(() => {
    // Un article sans slug ne peut pas être retrouvé dans le menu du serveur :
    // on le SIGNALE plutôt que de l'omettre en silence. Une commande amputée
    // d'un plat que personne ne remarque est pire qu'un refus lisible.
    const utilisables = lignes.filter(
      (l) => l.slug && l.itemStatus !== "rejected",
    );
    const refusees = lignes.filter((l) => !l.slug && l.itemStatus !== "rejected");

    const payload = {
      v: 1,
      t: tableLabel ? `T${tableLabel}` : "",
      n: convive ?? "",
      c: note.trim(),
      i: utilisables.map((l) => ({
        p: l.slug as string,
        q: l.qty,
        // `o` : type et suppléments choisis. `m` : la consigne du convive.
        ...(l.options ? { o: l.options } : {}),
        ...(l.comment ? { m: l.comment } : {}),
      })),
    };

    const charge = JSON.stringify(payload);
    return { charge, octets: new TextEncoder().encode(charge).length, refusees };
  }, [lignes, tableLabel, note, convive]);

  const tropGros = octets > OCTETS_MAX;
  const rien = !lignes.some((l) => l.slug && l.itemStatus !== "rejected");

  return (
    <>
      <button
        type="button"
        onClick={() => setOuvert(true)}
        disabled={rien}
        style={{
          width: "100%",
          height: 46,
          borderRadius: 23,
          border: `1.5px solid ${colors.brand}`,
          background: "#fff",
          color: colors.brand,
          font: "700 13.5px var(--font)",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          gap: 9,
          opacity: rien ? 0.5 : 1,
        }}
      >
        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
          <rect x="3" y="3" width="7" height="7" rx="1.5" />
          <rect x="14" y="3" width="7" height="7" rx="1.5" />
          <rect x="3" y="14" width="7" height="7" rx="1.5" />
          <path d="M14 14h3v3h-3zM19 19h2v2h-2z" />
        </svg>
        Montrer au serveur
      </button>

      {ouvert && (
        <div
          onClick={() => setOuvert(false)}
          style={{
            position: "absolute",
            inset: 0,
            zIndex: 80,
            // BLANC FRANC, pas le fond de l'app : un QR se lit sur du blanc, et
            // l'écran poussé au maximum de sa luminosité par le contraste est
            // ce qui fait la différence dans une salle sombre.
            background: "#fff",
            display: "flex",
            flexDirection: "column",
            alignItems: "center",
            justifyContent: "center",
            padding: 22,
            gap: 16,
          }}
        >
          <div style={{ font: "800 18px var(--font)", color: "#1A1520", textAlign: "center" }}>
            Montrez cet écran au serveur
          </div>
          <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#5C5560", textAlign: "center", maxWidth: 300 }}>
            Il le scanne depuis son application. Votre commande part en cuisine
            sans que votre téléphone ait besoin du réseau du restaurant.
          </div>

          {tropGros ? (
            <div style={{ padding: "14px 16px", borderRadius: 14, background: "#FDECEC", color: "#B23B3B", font: "600 13px/1.6 var(--font)", textAlign: "center", maxWidth: 320 }}>
              Commande trop longue pour un seul code ({octets} caractères).
              Demandez au serveur de la saisir, ou envoyez-la en deux fois.
            </div>
          ) : (
            <div style={{ padding: 14, background: "#fff", borderRadius: 18, boxShadow: "0 10px 30px rgba(23,19,28,.12)" }}>
              <QRCodeSVG
                value={charge}
                size={276}
                marginSize={0}
                bgColor="#FFFFFF"
                fgColor="#000000"
                // Correction « L » : le maximum de données pour une taille de
                // module donnée. Un écran de téléphone n'est ni sale ni
                // déchiré — la redondance qui protège un ticket papier ne sert
                // ici qu'à rétrécir les modules.
                level="L"
              />
            </div>
          )}

          {refusees.length > 0 && (
            <div style={{ font: "600 12px/1.5 var(--font)", color: "#C7841E", textAlign: "center", maxWidth: 300 }}>
              {refusees.length} article{refusees.length > 1 ? "s" : ""} ne peut pas
              être transmis ainsi ({refusees.map((l) => l.name).join(", ")}) —
              signalez-le au serveur.
            </div>
          )}

          <button
            type="button"
            onClick={() => setOuvert(false)}
            style={{ height: 46, padding: "0 26px", borderRadius: 23, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "700 13px var(--font)" }}
          >
            Fermer
          </button>
        </div>
      )}
    </>
  );
}
