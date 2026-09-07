"use client";

import { useEffect, useState } from "react";
import { settleCashOrder, journaliserOperation } from "@/lib/admin-actions";
import { identiteCourante } from "@/components/admin/IdentitePin";
import { laCaisse } from "@/lib/caisse";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Gestes de CAISSE sur une commande : encaisser, réimprimer, ouvrir le tiroir.
 *
 * `OrderPanel` est un composant serveur — il ne peut pas appeler
 * `window.guestoCaisse`. Ces trois boutons sont donc regroupés ici, dans le
 * seul composant client de ce panneau.
 *
 * Dans un navigateur ordinaire, l'encaissement fonctionne comme avant ; seuls
 * le tiroir et la réimpression silencieuse disparaissent, puisque le navigateur
 * ne sait pas les faire.
 */

const bouton: React.CSSProperties = {
  width: "100%",
  height: 46,
  borderRadius: 13,
  border: "none",
  font: "700 14px var(--font)",
  cursor: "pointer",
};

/**
 * Encaissement en espèces, avec ouverture du tiroir.
 *
 * ── Le tiroir s'ouvre à l'APPUI, pas au retour du serveur ──────────────────
 * L'action serveur met 200 à 400 ms. Un caissier qui appuie et attend devant
 * un tiroir fermé rappuie — et l'attente est exactement le moment où il tend
 * la main. L'impulsion part donc immédiatement, avant l'aller-retour.
 *
 * Ce n'est pas un pari : si l'encaissement échouait ensuite, le tiroir se
 * serait ouvert pour rien — un inconvénient sans conséquence, là où l'inverse
 * (un tiroir en retard) fait rater le geste.
 */
export function EncaisserEspeces({
  orderId,
  numero,
}: {
  orderId: string;
  numero: number;
}) {
  return (
    <form
      action={settleCashOrder}
      onSubmit={() => {
        const qui = identiteCourante();
        const caisse = laCaisse();
        // Best-effort et sans `await` : l'encaissement ne doit jamais attendre
        // le tiroir. Un tiroir muet est un ennui, une caisse bloquée est une
        // file d'attente.
        void caisse?.ouvrirTiroir({
          raison: `encaissement espèces · commande #${numero}${qui ? ` · ${qui.nom}` : ""}`,
        });
        void journaliserOperation({
          type: "tiroir",
          serverId: qui?.serverId,
          nom: qui?.nom,
          orderId,
          motif: `encaissement espèces · commande #${numero}`,
        });
      }}
    >
      <input type="hidden" name="id" value={orderId} />
      <SubmitButton
        pendingLabel="Encaissement…"
        confirmTitle="Confirmer l'encaissement ?"
        confirm="La commande sera marquée PAYÉE et la table libérée. À valider seulement une fois l'argent reçu."
        confirmLabel="Encaisser"
        style={{ ...bouton, background: colors.brand, color: "#fff", boxShadow: "0 10px 22px rgba(244,104,46,.3)" }}
      >
        Encaisser en espèces
      </SubmitButton>
    </form>
  );
}

/**
 * Réimpression du ticket, et ouverture manuelle du tiroir.
 *
 * Les deux n'apparaissent QUE dans la caisse Windows : dans un navigateur,
 * `window.guestoCaisse` n'existe pas et ces gestes n'ont pas de sens.
 */
export function ActionsCaisse({ orderId, numero }: { orderId: string; numero: number }) {
  const [dansLaCaisse, setDansLaCaisse] = useState(false);
  const [message, setMessage] = useState<{ texte: string; erreur: boolean } | null>(null);

  useEffect(() => {
    setDansLaCaisse(!!laCaisse());
  }, []);

  if (!dansLaCaisse) return null;

  const dire = (texte: string, erreur = false) => {
    setMessage({ texte, erreur });
    setTimeout(() => setMessage(null), 4000);
  };

  const reimprimer = async () => {
    const caisse = laCaisse();
    if (!caisse) return;
    const cfg = await caisse.reglagesLire();
    const assoc = cfg.imprimantes ?? {};
    // Le reçu part sur l'imprimante du TIROIR — celle de la caisse. À défaut,
    // sur l'imprimante par défaut du poste.
    const imprimante = cfg.stationTiroir ? assoc[cfg.stationTiroir] : "";

    const r = await caisse.imprimer({
      // Sans `station` : le ticket porte TOUTE la commande, avec ses prix et
      // sa ventilation TVA. C'est un reçu, pas un bon de production.
      url: `${window.location.origin}/admin/ticket/${orderId}?auto=1`,
      imprimante,
      // Clé horodatée : une réimpression est un geste VOLONTAIRE, elle ne doit
      // pas être avalée par l'anti-doublon comme un événement en double.
      cle: `reimpression:${orderId}:${Date.now()}`,
    });
    dire(r.erreur ?? "Ticket envoyé à l'imprimante.", !!r.erreur);
  };

  const ouvrirTiroir = async () => {
    const caisse = laCaisse();
    if (!caisse) return;
    const qui = identiteCourante();
    const r = await caisse.ouvrirTiroir({
      raison: `ouverture manuelle · commande #${numero}${qui ? ` · ${qui.nom}` : ""}`,
    });
    // Une ouverture MANUELLE est le geste le plus sensible de la caisse : elle
    // est journalisée en base, nominativement, même si le tiroir a refusé.
    void journaliserOperation({
      type: "tiroir",
      serverId: qui?.serverId,
      nom: qui?.nom,
      orderId,
      motif: r.erreur ? `ouverture manuelle REFUSÉE : ${r.erreur}` : "ouverture manuelle",
    });
    dire(r.erreur ?? "Tiroir ouvert.", !!r.erreur);
  };

  return (
    <>
      <div style={{ display: "flex", gap: 10 }}>
        <button
          type="button"
          onClick={reimprimer}
          style={{ ...bouton, flex: 1, background: "#fff", color: "#5C5560", border: "1px solid #DCD6D0", font: "600 13px var(--font)" }}
        >
          🖨️ Réimprimer
        </button>
        <button
          type="button"
          onClick={ouvrirTiroir}
          style={{ ...bouton, flex: 1, background: "#fff", color: "#5C5560", border: "1px solid #DCD6D0", font: "600 13px var(--font)" }}
          title="Chaque ouverture manuelle est enregistrée dans le journal de la caisse"
        >
          💶 Ouvrir le tiroir
        </button>
      </div>
      {message && (
        <div style={{ font: "600 12px var(--font)", color: message.erreur ? "#B23B3B" : "#1F7A4C" }}>
          {message.texte}
        </div>
      )}
    </>
  );
}
