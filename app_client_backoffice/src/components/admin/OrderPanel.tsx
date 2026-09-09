import Link from "next/link";
import type { AdminOrderDetail, OrderStatus, OrderWorkflow, PaymentStatus } from "@/data/admin";
import { FULL_WORKFLOW, displayStatus, nextManualStep, readyToCash } from "@/data/admin";
import { advanceOrder, cancelOrder } from "@/lib/admin-actions";
import { EncaisserEspeces, ActionsCaisse } from "@/components/admin/CaisseCommande";
import {
  AjouterArticle,
  AnnulerReglement,
  Encaissement,
  GestesLigne,
  QuantiteLigne,
  RemiseNote,
  TransfertNote,
} from "@/components/admin/GestesNote";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import SubmitButton from "@/components/ui/SubmitButton";

/** Couleurs des chips de statut de commande — partagées tables/dashboard. */
export const ORDER_STATUS_COLORS: Record<OrderStatus, { bg: string; fg: string; dot: string }> = {
  "en attente": { bg: "#FDF0E3", fg: "#C7841E", dot: "#C7841E" },
  "confirmée": { bg: "#FCEAE2", fg: "#F4682E", dot: "#F4682E" },
  "en préparation": { bg: "#EAF1FE", fg: "#4285F4", dot: "#4285F4" },
  // Sans étape « Prête » : encaissable, donc la couleur de ce qui attend un
  // geste de la caisse — pas le bleu « la cuisine s'en occupe ».
  "à encaisser": { bg: "#FDF0E3", fg: "#C7841E", dot: "#C7841E" },
  "prête": { bg: "#E7F6EC", fg: "#1F9D5B", dot: "#1F9D5B" },
  "payée": { bg: "#E7F6EC", fg: "#1F9D5B", dot: "#1F9D5B" },
  "annulée": { bg: "#FDECEC", fg: "#D64545", dot: "#D64545" },
};
export const PAYMENT_COLORS: Record<PaymentStatus, { bg: string; fg: string }> = {
  "payée": { bg: "#E7F6EC", fg: "#1F9D5B" },
  "partielle": { bg: "#F5EEF9", fg: "#8A4FBE" },
  "non payée": { bg: "#FDF0E3", fg: "#C7841E" },
};

/** Panneau latéral : détail + actions du cycle de vie. Les actions passent par
 *  la RLS et le trigger enforce_order_transition — aucune étape ne peut être
 *  sautée, et rien ne part en cuisine avant la confirmation du serveur. */
export default function OrderPanel({
  detail,
  closeHref,
  workflow = FULL_WORKFLOW,
  tables = [],
  autresCommandes = [],
}: {
  detail: AdminOrderDetail;
  closeHref: string;
  /** Parcours du restaurant : certaines étapes peuvent avoir été retirées. */
  workflow?: OrderWorkflow;
  /**
   * Tables du restaurant, pour le déplacement. Vide = le bloc « déplacer ou
   * regrouper » ne s'affiche pas : un sélecteur sans destination n'aide
   * personne, et toutes les pages n'ont pas besoin de charger la salle.
   */
  tables?: { id: string; label: string }[];
  /** Autres commandes vivantes, candidates au regroupement. */
  autresCommandes?: { id: string; libelle: string }[];
}) {
  const statut = displayStatus(detail.status, workflow);
  /**
   * Une note encore VIVANTE : on peut y toucher.
   *
   * `served` en fait partie — c'est justement là qu'on ajoute le café et le
   * dessert, et que le convive lui-même a le droit d'ajouter depuis son
   * téléphone. L'exclure aurait laissé la caisse plus démunie que le client.
   */
  const ouverte = !["paid", "cancelled"].includes(detail.statusRaw);
  const etapeSuivante = nextManualStep(detail.statusRaw, workflow);
  const st = ORDER_STATUS_COLORS[statut];
  const actionBtn: React.CSSProperties = {
    width: "100%",
    height: 48,
    borderRadius: 13,
    border: "none",
    font: "700 14px var(--font)",
    cursor: "pointer",
  };

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 60, display: "flex", justifyContent: "flex-end" }}>
      <Link href={closeHref} aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <aside className="noscroll" style={{ position: "relative", width: 430, maxWidth: "94vw", height: "100%", background: "#fff", boxShadow: "-24px 0 60px rgba(23,19,28,.18)", padding: "26px 26px 30px", overflowY: "auto", fontFamily: "var(--font)" }}>
        {/* entête */}
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div>
            <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>Commande #{detail.number}</div>
            <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
              Table {detail.table.replace(/^T/, "")} · {detail.time}
            </div>
          </div>
          <Link href={closeHref} aria-label="Fermer" style={{ width: 34, height: 34, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        {/* statut + paiement + serveur */}
        <div style={{ display: "flex", alignItems: "center", gap: 8, marginTop: 16 }}>
          <span style={{ padding: "6px 13px", borderRadius: 11, background: st.bg, color: st.fg, font: "600 12px var(--font)", textTransform: "capitalize" }}>{detail.status}</span>
          <span style={{ padding: "6px 13px", borderRadius: 11, background: PAYMENT_COLORS[detail.payment].bg, color: PAYMENT_COLORS[detail.payment].fg, font: "600 12px var(--font)", textTransform: "capitalize" }}>{detail.payment}</span>
          {detail.server && (
            <span style={{ marginLeft: "auto", display: "flex", alignItems: "center", gap: 7 }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img loading="lazy" decoding="async" src={detail.server.avatar} alt={detail.server.name} style={{ width: 26, height: 26, borderRadius: 8, objectFit: "cover" }} />
              <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>{detail.server.name.split(" ")[0]}</span>
            </span>
          )}
        </div>

        {/* CANAL DE VENTE — affiché seulement quand il n'est PAS « sur place ».
            Le cas normal n'a pas besoin d'être annoncé ; à emporter et
            livraison, eux, changent tout : la présentation en cuisine, qui
            vient chercher, et ce qu'il y a à facturer en plus. */}
        {detail.canal !== "sur_place" && (
          <div style={{ marginTop: 16, padding: "13px 15px", borderRadius: 14, background: "#FFF4E8", border: "1px solid #F0DCBC" }}>
            <div style={{ font: "800 10.5px var(--font)", color: "#8A6A1F", letterSpacing: ".06em" }}>
              {detail.canal === "livraison" ? "LIVRAISON" : "À EMPORTER"}
              {detail.heureVoulue &&
                ` · POUR ${new Date(detail.heureVoulue).toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" })}`}
            </div>
            {detail.adresseLivraison && (
              <div style={{ font: "600 13.5px/1.5 var(--font)", color: "#1A1520", marginTop: 5 }}>
                {detail.adresseLivraison}
              </div>
            )}
            {detail.fraisLivraison > 0 && (
              <div style={{ font: "600 12px var(--font)", color: "#8A6A1F", marginTop: 4 }}>
                Frais de livraison : {price(detail.fraisLivraison)} — compris dans le total.
              </div>
            )}
          </div>
        )}

        {/* NUMÉRO DE RAPPEL — commandes passées par le lien « En ligne ».
            Le convive n'est pas dans la salle : c'est le seul moyen de le
            joindre, et il doit être composable d'un doigt depuis la caisse. */}
        {detail.contactPhone && (
          <a
            href={`tel:${detail.contactPhone.replace(/[^\d+]/g, "")}`}
            style={{ display: "flex", alignItems: "center", gap: 11, marginTop: 16, padding: "12px 14px", borderRadius: 13, background: "#EAF4EE", border: "1px solid #CBE5D5", textDecoration: "none" }}
          >
            <span style={{ width: 34, height: 34, borderRadius: 11, flex: "none", background: "#1F8A5B", display: "flex", alignItems: "center", justifyContent: "center" }}>
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="1.9">
                <path d="M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3 19.5 19.5 0 01-6-6 19.8 19.8 0 01-3-8.6A2 2 0 014.1 2h3a2 2 0 012 1.7c.1.9.3 1.8.7 2.7a2 2 0 01-.5 2.1L8.1 9.9a16 16 0 006 6l1.4-1.2a2 2 0 012.1-.5c.9.4 1.8.6 2.7.7a2 2 0 011.7 2z" />
              </svg>
            </span>
            <span style={{ minWidth: 0 }}>
              <span style={{ display: "block", font: "700 10.5px var(--font)", color: "#1F7A4C", letterSpacing: ".05em" }}>
                CLIENT À RAPPELER · COMMANDE EN LIGNE
              </span>
              <span style={{ display: "block", font: "800 17px var(--font)", color: "#125C37", marginTop: 2 }}>
                {detail.contactPhone}
              </span>
            </span>
          </a>
        )}

        {/* Commentaire transmis par le client avec sa commande. */}
        {detail.note && (
          <div style={{ marginTop: 16, padding: "12px 14px", borderRadius: 13, background: "#FFF6EC" }}>
            <div style={{ font: "700 10.5px var(--font)", color: "#C7841E", letterSpacing: ".05em", marginBottom: 4 }}>COMMENTAIRE DU CLIENT</div>
            <div style={{ font: "600 14px/1.5 var(--font)", color: "#1A1520" }}>{detail.note}</div>
          </div>
        )}

        {/* articles */}
        <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "22px 0 10px" }}>ARTICLES</div>
        <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
          {detail.items.map((it) => (
            <div key={it.id} style={{ display: "flex", alignItems: "center", gap: 12, padding: 10, borderRadius: 13, background: "#F9F7F5" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img loading="lazy" decoding="async" src={it.image} alt={it.name} style={{ width: 44, height: 44, borderRadius: 10, objectFit: "cover" }} />
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ font: "600 13px var(--font)", color: "#1A1520", textDecoration: it.itemStatus === "rejected" ? "line-through" : "none" }}>{it.qty} × {it.name}</div>
                {/* TYPE ET SUPPLÉMENTS choisis (« Fraise, + 2 × Nutella »).
                    C'est ce qu'il faut préparer : en 11 px gris, cela se lisait
                    comme une mention légale, et un supplément oublié revient en
                    salle. Même taille que le nom du plat, et la couleur de la
                    marque. */}
                {it.note && (
                  <div style={{ display: "flex", alignItems: "baseline", gap: 6, marginTop: 4 }}>
                    <span style={{ font: "700 12px var(--font)", color: colors.brand, flex: "none" }}>＋</span>
                    <span style={{ font: "700 13px/1.45 var(--font)", color: colors.brand }}>{it.note}</span>
                  </div>
                )}
                {/* CONSIGNE DU CONVIVE pour ce plat. Elle peut porter une
                    allergie : c'est la ligne de tout le panneau qui doit se
                    lire à bout de bras, au-dessus du comptoir. */}
                {it.clientNote && (
                  <div style={{ display: "flex", alignItems: "flex-start", gap: 7, marginTop: 6, padding: "7px 10px", borderRadius: 10, background: "#FDF0E3", border: "1px solid #F0DCBC", color: "#8A6A1F" }}>
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" style={{ flex: "none", marginTop: 2 }}>
                      <path d="M12 9v4M12 17h.01M10.3 3.9L2.4 17a2 2 0 001.7 3h15.8a2 2 0 001.7-3L13.7 3.9a2 2 0 00-3.4 0z" />
                    </svg>
                    <span style={{ font: "700 13px/1.45 var(--font)" }}>{it.clientNote}</span>
                  </div>
                )}
                {/* Ajout client après confirmation : le SERVEUR tranche depuis
                    son app — ici on ne fait qu'informer l'owner. */}
                {it.itemStatus === "pending" && (
                  <span style={{ display: "inline-block", marginTop: 3, padding: "2px 8px", borderRadius: 8, background: "#FDF0E3", color: "#C7841E", font: "600 10.5px var(--font)" }}>
                    Ajout à valider par le serveur
                  </span>
                )}
                {it.itemStatus === "rejected" && (
                  <span style={{ display: "inline-block", marginTop: 3, padding: "2px 8px", borderRadius: 8, background: "#F0EDEA", color: "#8b8490", font: "600 10.5px var(--font)" }}>
                    {it.annuleMotif ? `Annulé — ${it.annuleMotif}` : "Refusé"}
                  </span>
                )}
                {/* Remise, plat offert, annulation. Repliés : ce sont des
                    gestes rares, et un bouton d'annulation aussi visible que
                    le reste se fait appuyer par erreur. */}
                <GestesLigne
                  itemId={it.id}
                  nom={it.name}
                  remise={it.remise}
                  offert={it.offert}
                  annule={it.itemStatus === "rejected"}
                />
                {/* Correction de quantité — le geste le plus banal du
                    comptoir, et le seul qui manquait vraiment. */}
                {ouverte && it.itemStatus !== "rejected" && (
                  <QuantiteLigne itemId={it.id} qty={it.qty} />
                )}
              </div>
              <span style={{ textAlign: "right", flex: "none" }}>
                {/* Le prix BARRÉ quand la ligne a été réduite : sans le prix
                    d'origine à côté, personne ne voit qu'une remise a été
                    accordée — et c'est précisément ce qu'il faut voir. */}
                {(it.offert || it.remise > 0) && (
                  <span style={{ display: "block", font: "500 11px var(--font)", color: "#B0A8AE", textDecoration: "line-through" }}>
                    {price(it.total)}
                  </span>
                )}
                <span style={{ font: "700 13px var(--font)", color: it.offert ? colors.success : "#1A1520" }}>
                  {it.offert ? "Offert" : price(Math.max(it.total - it.remise, 0))}
                </span>
              </span>
            </div>
          ))}
        </div>

        {detail.remise > 0 && (
          <div style={{ display: "flex", justifyContent: "space-between", padding: "14px 4px 0", font: "600 13px var(--font)", color: colors.brand }}>
            <span>Remise sur la note{detail.remiseMotif ? ` · ${detail.remiseMotif}` : ""}</span>
            <span>− {price(detail.remise)}</span>
          </div>
        )}

        <div style={{ display: "flex", justifyContent: "space-between", padding: "16px 4px 0", font: "700 16px var(--font)", color: "#1A1520" }}>
          <span>Total</span>
          <span>{price(detail.total)}</span>
        </div>

        {/* RESTE À ENCAISSER — affiché seulement s'il diffère du total,
            c'est-à-dire dès qu'un règlement partiel est passé. L'afficher
            toujours ferait deux fois le même chiffre, et on finirait par ne
            plus lire ni l'un ni l'autre. */}
        {detail.paiementsAvances && detail.restant > 0 && detail.restant !== detail.total && (
          <div style={{ display: "flex", justifyContent: "space-between", padding: "6px 4px 0", font: "700 14px var(--font)", color: colors.brand }}>
            <span>Reste à encaisser</span>
            <span>{price(detail.restant)}</span>
          </div>
        )}

        {/* paiements */}
        {detail.payments.length > 0 && (
          <>
            <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "20px 0 8px" }}>PAIEMENTS</div>
            {detail.payments.map((p) => (
              <div key={p.id} style={{ display: "flex", alignItems: "center", flexWrap: "wrap", gap: 8, justifyContent: "space-between", font: "500 12px var(--font)", color: "#5C5560", padding: "5px 4px" }}>
                <span style={{ textTransform: "capitalize" }}>
                  {p.provider.replace(/_/g, " ")} · {p.at}
                  {p.state === "refunded" && " · annulé"}
                </span>
                <span style={{ display: "flex", alignItems: "center", gap: 8 }}>
                  <span
                    style={{
                      font: "600 12px var(--font)",
                      color: p.state === "succeeded" ? colors.success : colors.amber,
                      textDecoration: p.state === "refunded" ? "line-through" : "none",
                    }}
                  >
                    {price(p.amount)}
                  </span>
                  {/* Un règlement ne se SUPPRIME pas — il se marque annulé, et
                      reste au journal. Effacer une ligne de caisse, même
                      fausse, c'est ce qu'on ne fait jamais. */}
                  {p.state === "succeeded" && detail.paiementsAvances && (
                    <AnnulerReglement paymentId={p.id} />
                  )}
                </span>
              </div>
            ))}
          </>
        )}

        {/* chronologie */}
        <div style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em", margin: "20px 0 8px" }}>CHRONOLOGIE</div>
        <div style={{ display: "flex", flexDirection: "column", gap: 7 }}>
          {detail.timeline.map((t) => (
            <div key={t.label} style={{ display: "flex", alignItems: "center", gap: 10 }}>
              <span style={{ width: 9, height: 9, borderRadius: "50%", background: t.at ? colors.success : "#E4DFDA" }} />
              <span style={{ font: "500 12px var(--font)", color: t.at ? "#1A1520" : "#B0A8AE", flex: 1 }}>{t.label}</span>
              <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>
                {t.at ? new Date(t.at).toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" }) : "—"}
              </span>
            </div>
          ))}
        </div>

        {/* actions */}
        <div style={{ display: "flex", flexDirection: "column", gap: 10, marginTop: 26 }}>
          {detail.statusRaw === "pending_confirmation" && !workflow.skipConfirmation && (
            <div style={{ padding: "12px 14px", borderRadius: 12, background: "#FDF0E3", font: "500 12px/1.5 var(--font)", color: "#C7841E" }}>
              En attente de confirmation par le serveur en salle — la commande ne part en cuisine qu&apos;après sa validation manuelle.
            </div>
          )}
          {/* L'étape suivante que ce restaurant fait poser à la main. Les
              étapes retirées sont franchies par l'action elle-même. */}
          {etapeSuivante && (
            <form action={advanceOrder}>
              <input type="hidden" name="id" value={detail.id} />
              <input type="hidden" name="next" value={etapeSuivante.to} />
              <SubmitButton
                pendingLabel="…"
                style={{
                  ...actionBtn,
                  background: etapeSuivante.to === "served" ? colors.success : colors.info,
                  color: "#fff",
                }}
              >
                {etapeSuivante.to === "served" ? "Marquer prête" : "Lancer en préparation"}
              </SubmitButton>
            </form>
          )}
          {/* ENCAISSEMENT.
              Avec `paiements-multiples.sql` : le panneau complet — plusieurs
              moyens, règlement partiel, partage entre convives.
              Sans lui : le bouton « espèces » d'avant, qui solde la note d'un
              coup. On ne propose JAMAIS les deux — un encaissement partiel par
              carte suivi d'un « tout en espèces » marquerait la note payée sans
              enregistrer le second montant. */}
          {readyToCash(detail.statusRaw, workflow) &&
            (detail.paiementsAvances ? (
              <Encaissement
                orderId={detail.id}
                restant={detail.restant}
                guestCount={detail.guestCount}
                repartition={detail.repartition}
                articles={detail.items
                  .filter((it) => it.itemStatus !== "rejected" && !it.offert)
                  .map((it) => ({
                    id: it.id,
                    nom: `${it.qty} × ${it.name}`,
                    total: Math.max(it.total - it.remise, 0),
                  }))}
              />
            ) : (
              <EncaisserEspeces orderId={detail.id} numero={detail.number} />
            ))}

          {/* Ajouter un produit : le café oublié, la deuxième tournée. */}
          {ouverte && <AjouterArticle orderId={detail.id} />}

          {/* Remise sur la note : possible tant qu'elle n'est pas close. */}
          {ouverte && <RemiseNote orderId={detail.id} remise={detail.remise} />}

          {/* Déplacement et regroupement — seulement si la page a chargé la
              salle, et sur une note encore vivante. */}
          {tables.length > 0 && ouverte && (
            <TransfertNote
              orderId={detail.id}
              tableActuelle={detail.table}
              tables={tables}
              autresCommandes={autresCommandes}
            />
          )}
          {/* ANNULATION — jusqu'à « prête » incluse.
              Le cycle l'autorise explicitement (`served → cancelled`, pour un
              plat renvoyé ou un client parti sans régler), et la LISTE des
              commandes le proposait déjà : ce panneau était le seul endroit
              où le bouton manquait, c'est-à-dire celui où on le cherche. */}
          {ouverte && (
            <form action={cancelOrder}>
              <input type="hidden" name="id" value={detail.id} />
              <SubmitButton
                danger
                pendingLabel="Annulation…"
                confirmTitle="Annuler cette commande ?"
                confirm={
                  detail.statusRaw === "served"
                    ? "Cette commande a déjà été servie : les plats sont sortis de cuisine. Le client et le serveur en sont informés. Pour ne retirer QU'UN plat, annulez plutôt la ligne — le motif est alors enregistré."
                    : "Le client et le serveur en sont informés. Si la cuisine a déjà commencé, prévenez-la également."
                }
                confirmLabel="Oui, annuler"
                abortLabel="Retour"
                style={{ ...actionBtn, background: "#fff", color: colors.danger, border: `1px solid ${colors.danger}44` }}
              >
                Annuler la commande
              </SubmitButton>
            </form>
          )}

          {/* Réimpression et tiroir : n'apparaissent QUE dans la caisse
              Windows — un navigateur ne sait ni imprimer en silence, ni
              ouvrir un tiroir. */}
          <ActionsCaisse orderId={detail.id} numero={detail.number} />
        </div>
      </aside>
    </div>
  );
}
