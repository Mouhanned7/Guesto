"use client";

import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, useTransition } from "react";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { setItemQty, setItemComment, removeItem, submitSelection, callServer, cancelOrder } from "@/lib/order-actions";
import type { CartLine, CartServer, CartStatus } from "@/data/cart";
import StatusBar from "@/components/device/StatusBar";
import Icon from "@/components/ui/Icon";
import { PushOptIn } from "@/components/push/OneSignalProvider";
import OrderLive from "@/components/cart/OrderLive";
import ReviewModal from "@/components/cart/ReviewModal";
import PassePlatQr from "@/components/cart/PassePlatQr";

/** Plat notable dans le pop-up d'avis (rattaché à un produit du menu). */
type ReviewLine = { slug: string; name: string; image: string };

/** Habillage du bandeau d'étape, par statut de commande. */
const STEP_STYLE: Record<
  string,
  { bg: string; dot: string; title: string; sub: string }
> = {
  pending_confirmation: {
    bg: "#FDF0E3",
    dot: "#C7841E",
    title: "Commande envoyée !",
    sub: "Le serveur arrive à votre table pour confirmer.",
  },
  confirmed: {
    bg: "#EAF2FD",
    dot: "#2A6FDB",
    title: "Commande confirmée ✔",
    sub: "Votre commande part en cuisine.",
  },
  preparing: {
    bg: "#F3EDFA",
    dot: "#8A4FBE",
    title: "En préparation 👨‍🍳",
    sub: "La cuisine s'active — encore un peu de patience.",
  },
  served: {
    bg: "#E7F6EC",
    dot: "#1F8A5B",
    title: "Prête — bon appétit !",
    sub: "Réglez quand vous le souhaitez, depuis cette page.",
  },
};

/**
 * Motifs proposés au client. Ils alimentent `orders.cancel_reason`, donc les
 * statistiques du back-office : un motif libre ne serait pas exploitable.
 */
const CANCEL_REASONS = [
  "Je me suis trompé de commande",
  "L'attente est trop longue",
  "Je dois partir",
  "Autre raison",
];

export default function CartView({
  orderId,
  status,
  orderNumber,
  paymentStatus = "unpaid",
  hasPendingPayment = false,
  items,
  tableLabel = "",
  remoteTable = false,
  server = null,
  initialNote = "",
  logo,
  avatar,
  googleMapsUrl = null,
  instagramUrl = null,
  facebookUrl = null,
}: {
  orderId: string | null;
  status: CartStatus;
  orderNumber: number | null;
  paymentStatus?: string;
  hasPendingPayment?: boolean;
  items: CartLine[];
  /** Numéro de table, sans le « T » — celui du chevalet posé devant le client. */
  tableLabel?: string;
  /**
   * `true` quand la commande passe par la table « En ligne » — le lien
   * partagé, pas un chevalet dans la salle. Le convive n'est alors pas
   * forcément sur place : on lui propose de laisser un numéro de rappel.
   */
  remoteTable?: boolean;
  /** Serveur assigné à la commande, connu dès qu'il l'a confirmée. */
  server?: CartServer | null;
  /** Commentaire déjà enregistré sur la commande (relu après envoi). */
  initialNote?: string;
  logo: string;
  avatar: string;
  /** Liens publics du restaurant — proposés dans le pop-up d'avis. */
  googleMapsUrl?: string | null;
  instagramUrl?: string | null;
  facebookUrl?: string | null;
}) {
  const router = useRouter();
  const [rows, setRows] = useState(items);
  // Commentaire pour la cuisine — envoyé AVEC la commande, modifiable jusque-là.
  const [note, setNote] = useState(initialNote);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();
  // Avis proposé UNE fois, à l'encaissement confirmé (cf. plus bas).
  const [showReview, setShowReview] = useState(false);
  const [reviewDone, setReviewDone] = useState(false);

  const editable = status === "selection" && orderId !== null;

  /**
   * Peut-on encore poser une consigne sur CE plat ?
   *
   * Tant que la commande est modifiable, évidemment. Mais aussi sur un ajout
   * « en attente de validation » : le serveur ne l'a pas encore accepté, donc
   * il n'est pas parti en cuisine — c'est précisément le moment où le convive
   * se souvient qu'il ne voulait pas d'oignons.
   *
   * Les quantités, elles, restent verrouillées : ce qui est déjà envoyé ne se
   * modifie plus, seule la consigne suit le plat.
   */
  const consigneOuverte = (l: CartLine) => editable || l.itemStatus === "pending";

  // ORDRE DES ÉTAPES (jamais court-circuité) : le paiement ne s'ouvre qu'une
  // fois la commande SERVIE — pas avant. Ensuite, c'est le serveur (ou le
  // back-office) qui confirme l'encaissement pour clôturer.
  const canPay = status === "served" && paymentStatus !== "paid" && !hasPendingPayment;
  const awaitingSettle =
    status === "served" && (paymentStatus === "paid" || hasPendingPayment);

  // Le suivi EN DIRECT de la commande est assuré par <OrderLive /> (rendu plus
  // bas) : statuts, lignes ajoutées par le serveur et encaissements.

  // ---- Avis : au bon moment, c'est-à-dire APRÈS l'encaissement ------------
  //
  // Le proposer dès la DEMANDE de paiement ne marchait pas : la page de
  // paiement se referme aussitôt qu'un règlement est en attente, et le pop-up
  // disparaissait au bout d'une seconde. On attend donc la confirmation du
  // SERVEUR.
  //
  // `getCart` ne remonte que les commandes jusqu'à « servie » : une fois
  // l'encaissement confirmé (statut `paid`), la commande QUITTE le panier. On
  // mémorise donc celle qui est en cours de règlement — avec ses plats, car
  // le panier sera vide ensuite — et on ouvre l'avis à sa disparition.
  const settlingRef = useRef<{ orderId: string; lines: ReviewLine[] } | null>(null);

  useEffect(() => {
    if (awaitingSettle && orderId) {
      settlingRef.current = {
        orderId,
        // Dédupliqué par slug : un même plat peut occuper plusieurs lignes
        // (ajout après confirmation) — une seule carte d'avis par plat.
        lines: rows
          .filter((l, i, arr) => l.slug && arr.findIndex((x) => x.slug === l.slug) === i)
          .map((l) => ({ slug: l.slug as string, name: l.name, image: l.image })),
      };
      return;
    }
    // La commande mémorisée n'est plus là : le serveur a clôturé la table.
    const settling = settlingRef.current;
    if (settling && orderId !== settling.orderId && !reviewDone) {
      setShowReview(true);
    }
  }, [awaitingSettle, orderId, rows, reviewDone]);

  const reviewLines = settlingRef.current?.lines ?? [];
  const reviewOrderId = settlingRef.current?.orderId ?? null;

  // Les lignes serveur (re-fetch) font foi dès que le panier n'est plus éditable.
  useEffect(() => setRows(items), [items]);

  const changeQty = (line: CartLine, delta: number) => {
    if (!editable) return;
    const next = line.qty + delta;
    // Optimiste : l'UI bouge tout de suite, Supabase suit (RLS côté serveur).
    setRows((rs) => (next <= 0 ? rs.filter((r) => r.id !== line.id) : rs.map((r) => (r.id === line.id ? { ...r, qty: next } : r))));
    startTransition(async () => {
      const res = next <= 0 ? await removeItem(line.id) : await setItemQty(line.id, next);
      if (res.error) {
        setError(res.error);
        router.refresh();
      }
    });
  };

  // Suppression directe d'une ligne (bouton corbeille), sans devoir marteler « − ».
  const removeLine = (line: CartLine) => {
    if (!editable) return;
    setRows((rs) => rs.filter((r) => r.id !== line.id));
    startTransition(async () => {
      const res = await removeItem(line.id);
      if (res.error) {
        setError(res.error);
        router.refresh();
      }
    });
  };

  // ---- Consigne par PLAT : un BOUTON sur la ligne -----------------------
  //
  // Elle s'ouvrait par un appui long. Un geste que rien n'annonce n'existe pas
  // pour le convive : il fallait le lui écrire au-dessus de la liste, et il
  // entrait en conflit avec le défilement (un doigt posé une demi-seconde de
  // trop ouvrait la fenêtre) comme avec le lien vers la fiche produit.
  const [noteFor, setNoteFor] = useState<CartLine | null>(null);
  const [draft, setDraft] = useState("");

  const openNote = (line: CartLine) => {
    setDraft(line.comment);
    setNoteFor(line);
  };

  const saveComment = () => {
    const line = noteFor;
    if (!line) return;
    const text = draft.trim().slice(0, 200);
    // Optimiste, comme les quantités : l'écran répond, l'écriture suit.
    setRows((rs) => rs.map((r) => (r.id === line.id ? { ...r, comment: text } : r)));
    setNoteFor(null);
    startTransition(async () => {
      const res = await setItemComment(line.id, text);
      if (res.error) {
        setError(res.error);
        router.refresh();
      }
    });
  };

  // ---- Envoi depuis la table « EN LIGNE » --------------------------------
  //
  // Cette table n'existe pas dans la salle : le lien a pu être ouvert depuis
  // Instagram, un flyer ou une vitrine. Le restaurant reçoit donc une commande
  // sans savoir si quelqu'un est là pour la retirer, et sans aucun moyen de
  // joindre le convive — ni table où se rendre, ni compte, ni téléphone.
  //
  // On le lui demande au moment de l'envoi. SANS L'EXIGER : quelqu'un qui est
  // déjà attablé n'a rien à donner, et lui barrer la route pour un numéro
  // inutile ferait perdre la commande.
  const [demandeTel, setDemandeTel] = useState(false);
  const [tel, setTel] = useState("");
  const telChiffres = tel.replace(/\D/g, "");
  const telValide = telChiffres.length >= 8;

  const submit = () => {
    if (!orderId) return;
    // Table « En ligne » : on passe d'abord par l'explication.
    if (remoteTable && !demandeTel) {
      setDemandeTel(true);
      return;
    }
    envoyer();
  };

  const envoyer = (numero?: string) => {
    if (!orderId) return;
    setDemandeTel(false);
    startTransition(async () => {
      const res = await submitSelection(orderId, note, numero);
      if (res.error) setError(res.error);
      else router.refresh();
    });
  };

  // Appel du serveur pendant l'attente de confirmation d'encaissement.
  const [called, setCalled] = useState(false);
  const callServerNow = () => {
    if (!orderId || called) return;
    startTransition(async () => {
      const res = await callServer(orderId);
      if (res.error) setError(res.error);
      else setCalled(true);
    });
  };

  // ---- Annulation, disponible à TOUTES les étapes non encaissées ----------
  // Après le paiement (`awaitingSettle`), il n'y a plus rien à annuler : la
  // somme est engagée, c'est un remboursement qui relève du serveur.
  const [cancelOpen, setCancelOpen] = useState(false);
  const canCancel = orderId !== null && !awaitingSettle;
  // Le prévenir : passé la confirmation, la cuisine a commencé.
  const cancelIsLate = status !== "selection" && status !== "pending_confirmation";

  const confirmCancel = (reason: string) => {
    if (!orderId) return;
    startTransition(async () => {
      const res = await cancelOrder(orderId, reason);
      setCancelOpen(false);
      if (res.error) setError(res.error);
      else router.refresh();
    });
  };

  // Les articles refusés par le serveur ne comptent pas dans l'addition
  // (le trigger SQL les exclut aussi de orders.total_amount).
  const subtotal = rows
    .filter((r) => r.itemStatus !== "rejected")
    .reduce((s, r) => s + r.price * r.qty, 0);

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        display: "flex",
        flexDirection: "column",
        background: "transparent",
      }}
    >
      {/* Statut de la commande en DIRECT (confirmée, en cuisine, servie…). */}
      <OrderLive orderId={orderId} />
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <Link href="/menu" aria-label="Menu" style={{ width: 44, height: 44, borderRadius: 13, display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={logo} alt="Logo" style={{ width: "100%", height: "100%", objectFit: "contain" }} />
        </Link>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Mon panier</span>
        <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
      </div>

      {/* items + summary — zone défilante : elle s'arrête toujours au ras de
          la zone d'action, quelle que soit la hauteur de celle-ci (bouton
          seul, + annulation, ou attente d'encaissement) : le Total reste
          atteignable au scroll. */}
      <div className="noscroll" style={{ flex: 1, minHeight: 0, overflowY: "auto", padding: "10px 24px 14px" }}>
        {error && (
          <div style={{ background: "#FDECEC", color: "#D64545", borderRadius: 14, padding: "12px 16px", font: "500 13px var(--font)", marginBottom: 14 }}>
            {error}
          </div>
        )}

        {/* ---- Bandeau d'étape : le client suit sa commande EN DIRECT ------
            L'ordre est imposé : envoyée → confirmée → en cuisine → servie →
            paiement → confirmation du serveur. Chaque étape a son bandeau. */}
        {status !== "selection" && (
          <div style={{ background: STEP_STYLE[status].bg, borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 18, marginBottom: 14, display: "flex", gap: 12, alignItems: "flex-start" }}>
            <span style={{ width: 10, height: 10, borderRadius: "50%", background: STEP_STYLE[status].dot, flex: "none", marginTop: 5, animation: awaitingSettle ? "none" : "pulse 1.6s ease-in-out infinite" }} />
            <div style={{ flex: 1 }}>
              <div style={{ font: "700 14px var(--font)", color: STEP_STYLE[status].dot }}>
                {awaitingSettle
                  ? hasPendingPayment
                    ? "Paiement demandé — le serveur arrive encaisser"
                    : "Paiement enregistré ✔"
                  : `${STEP_STYLE[status].title}${orderNumber ? ` · #${orderNumber}` : ""}`}
              </div>
              <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>
                {awaitingSettle
                  ? "Le serveur confirme l'encaissement pour clôturer votre table."
                  : STEP_STYLE[status].sub}
              </div>
              {/* QUI s'occupe de moi, et à QUELLE table je suis assis — les
                  deux questions que se pose un client qui attend. Le serveur
                  n'est connu qu'à partir de la confirmation ; avant, seule la
                  table s'affiche. */}
              {(tableLabel || server) && (
                <div style={{ display: "flex", alignItems: "center", gap: 9, flexWrap: "wrap", marginTop: 10 }}>
                  {tableLabel && (
                    <span style={{ display: "inline-flex", alignItems: "center", gap: 6, height: 30, padding: "0 11px", borderRadius: 15, background: "rgba(255,255,255,.75)", font: "700 12px var(--font)", color: colors.ink }}>
                      <Icon name="utensils" size={13} color={colors.inkMute} strokeWidth={2} />
                      Table {tableLabel}
                    </span>
                  )}
                  {server && (
                    <span style={{ display: "inline-flex", alignItems: "center", gap: 7, height: 30, padding: "0 12px 0 3px", borderRadius: 15, background: "rgba(255,255,255,.75)" }}>
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img
                        src={server.avatar}
                        alt=""
                        style={{ width: 24, height: 24, borderRadius: "50%", objectFit: "cover", flex: "none" }}
                      />
                      <span style={{ font: "600 12px var(--font)", color: colors.ink }}>{server.name}</span>
                    </span>
                  )}
                </div>
              )}

              {status === "pending_confirmation" && (
                /* Le suivi d'état a de la valeur maintenant : on propose le
                   push ici, sur un geste du client. */
                <PushOptIn
                  label="Me prévenir de l'avancement"
                  style={{ marginTop: 10, height: 38, font: "600 12px var(--font)" }}
                />
              )}
            </div>
          </div>
        )}

        {rows.length === 0 ? (
          <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: "38px 24px", textAlign: "center" }}>
            <Icon name="cart" size={34} color={colors.inkMute} strokeWidth={1.5} />
            <div style={{ font: "700 16px var(--font)", color: colors.ink, marginTop: 12 }}>Votre panier est vide</div>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>
              Parcourez le menu et ajoutez vos plats préférés.
            </div>
            <Link
              href="/menu"
              style={{ display: "inline-block", marginTop: 16, padding: "12px 26px", borderRadius: 24, background: colors.brand, color: "#fff", font: "700 14px var(--font)", textDecoration: "none" }}
            >
              Voir le menu
            </Link>
          </div>
        ) : (
          <>
            {rows.map((r) => (
              <div
                key={r.id}
                style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 12, marginBottom: 14, opacity: r.itemStatus === "rejected" ? 0.6 : 1 }}
              >
                <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
                <Link href={r.slug ? `/produit/${r.slug}` : "/menu"} style={{ width: 70, height: 70, borderRadius: 16, overflow: "hidden", flex: "none" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img loading="lazy" decoding="async" src={r.image} alt={r.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                </Link>
                {/* Tout le bloc texte mène aussi à la fiche produit. */}
                <Link href={r.slug ? `/produit/${r.slug}` : "/menu"} style={{ flex: 1, minWidth: 0, textDecoration: "none" }}>
                  <div style={{ font: "600 15px var(--font)", color: colors.ink, textDecoration: r.itemStatus === "rejected" ? "line-through" : "none" }}>{r.name}</div>
                  <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{r.options}</div>
                  {/* Consigne du convive pour CE plat — elle part en cuisine
                      avec lui, indépendamment du commentaire de commande. */}
                  {r.comment && (
                    <div style={{ marginTop: 5, padding: "5px 9px", borderRadius: 9, background: "#FDF0E3", color: "#8A6A1F", font: "600 11.5px/1.4 var(--font)" }}>
                      {r.comment}
                    </div>
                  )}
                  {/* Ajout après confirmation : son sort dépend du serveur. */}
                  {r.itemStatus === "pending" && (
                    <span style={{ display: "inline-block", marginTop: 5, padding: "3px 9px", borderRadius: 9, background: "#FDF0E3", color: "#C7841E", font: "600 11px var(--font)" }}>
                      En attente de validation
                    </span>
                  )}
                  {r.itemStatus === "rejected" && (
                    <span style={{ display: "inline-block", marginTop: 5, padding: "3px 9px", borderRadius: 9, background: "#FDECEC", color: "#D64545", font: "600 11px var(--font)" }}>
                      Refusé par le serveur
                    </span>
                  )}
                  <div style={{ font: "700 15px var(--font)", color: colors.brand, marginTop: 6 }}>{price(r.price * r.qty)}</div>
                </Link>
                {editable ? (
                  <div style={{ display: "flex", alignItems: "center", gap: 10, flex: "none" }}>
                    {/* Supprimer la ligne d'un geste, sans marteler « − ». */}
                    <button
                      onClick={() => removeLine(r)}
                      style={{ width: 30, height: 30, borderRadius: 9, background: "#FDECEC", display: "flex", alignItems: "center", justifyContent: "center" }}
                      aria-label={`Supprimer ${r.name}`}
                      title="Supprimer du panier"
                    >
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#D64545" strokeWidth="2"><path d="M3 6h18M8 6V4a1 1 0 011-1h6a1 1 0 011 1v2M6 6l1 15a1 1 0 001 1h8a1 1 0 001-1l1-15" /></svg>
                    </button>
                    <button
                      onClick={() => changeQty(r, -1)}
                      style={{ width: 30, height: 30, borderRadius: 9, background: colors.peachB, color: colors.brand, font: "700 18px var(--font)", lineHeight: 0 }}
                      aria-label="Diminuer"
                    >
                      −
                    </button>
                    <span style={{ font: "700 14px var(--font)", color: colors.ink }}>{r.qty}</span>
                    <button
                      onClick={() => changeQty(r, 1)}
                      style={{ width: 30, height: 30, borderRadius: 9, background: colors.brand, color: "#fff", font: "700 18px var(--font)", lineHeight: 0 }}
                      aria-label="Augmenter"
                    >
                      +
                    </button>
                  </div>
                ) : (
                  <span style={{ font: "700 14px var(--font)", color: colors.ink, flex: "none" }}>×{r.qty}</span>
                )}
                </div>

                {/* CONSIGNE POUR CE PLAT — le geste est maintenant visible.
                    Sous la ligne et non dans la colonne des quantités : là, il
                    aurait été le cinquième petit bouton d'une rangée déjà
                    serrée, et le convive vise avec le pouce. */}
                {consigneOuverte(r) && (
                  <button
                    onClick={() => openNote(r)}
                    style={{ width: "100%", marginTop: 10, height: 36, borderRadius: 12, background: r.comment ? "#FDF0E3" : colors.peachB, color: r.comment ? "#8A6A1F" : colors.brand, font: "600 12.5px var(--font)", display: "flex", alignItems: "center", justifyContent: "center", gap: 7 }}
                  >
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                      <path d="M21 11.5a8.4 8.4 0 01-9 8.4 8.5 8.5 0 01-3.8-.9L3 21l1.9-5.7a8.4 8.4 0 01-.9-3.8 8.4 8.4 0 018.4-8.5h.5a8.4 8.4 0 018 8v.5z" />
                    </svg>
                    {r.comment ? "Modifier la consigne" : "Ajouter une consigne"}
                  </button>
                )}
              </div>
            ))}

            {/* ---- Commentaire pour la cuisine (optionnel) ---------------
                Éditable tant que la commande n'est pas partie ; ensuite il
                s'affiche tel qu'il a été transmis au serveur. */}
            {status === "selection" ? (
              <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: "14px 16px", marginBottom: 14 }}>
                <label htmlFor="order-note" style={{ display: "block", font: "700 13px var(--font)", color: colors.ink, marginBottom: 8 }}>
                  Un mot pour la cuisine&nbsp;? <span style={{ font: "500 11px var(--font)", color: colors.inkMute }}>(optionnel)</span>
                </label>
                <textarea
                  id="order-note"
                  value={note}
                  onChange={(e) => setNote(e.target.value)}
                  maxLength={500}
                  placeholder="Ex. : sans oignons, allergie arachide, servir les plats ensemble…"
                  style={{ width: "100%", minHeight: 64, resize: "vertical", border: "1.5px solid #EDEAE6", borderRadius: 14, padding: "10px 12px", font: "500 13px/1.5 var(--font)", color: colors.ink, outline: "none", background: "#FBFAF8" }}
                />
              </div>
            ) : note.trim() ? (
              <div style={{ background: "#FFF6EC", borderRadius: 16, padding: "12px 16px", marginBottom: 14 }}>
                <div style={{ font: "700 11px var(--font)", color: colors.amber, letterSpacing: ".04em", marginBottom: 4 }}>VOTRE COMMENTAIRE</div>
                <div style={{ font: "500 13px/1.5 var(--font)", color: colors.ink }}>{note}</div>
              </div>
            ) : null}

            {/* summary */}
            <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 18, marginTop: 2 }}>
              <Row label="Sous-total" value={price(subtotal)} />
              <Row label="Service" value="Inclus" />
              <div style={{ height: 1, background: "#f0f0f0", margin: "6px 0 12px" }} />
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <span style={{ font: "700 16px var(--font)", color: colors.ink }}>Total</span>
                <span style={{ font: "800 18px var(--font)", color: colors.brand }}>{price(subtotal)}</span>
              </div>
            </div>
          </>
        )}
      </div>

      {/* ---- Action principale, selon l'étape ---------------------------
          selection            → « Envoyer au serveur »
          confirmée/en cuisine → étape affichée, paiement VERROUILLÉ
          servie               → « Passer au paiement »
          payée/espèces demandées → attente de la confirmation du serveur */}
      {/* 100 px de marge basse réservaient la place de la barre de navigation.
          Elle a disparu, et le bouton flottant ne s'affiche pas sur cet
          écran : cette bande restait vide pour rien, poussant le total et le
          bouton d'envoi hors de vue sur un petit téléphone. */}
      <div style={{ flex: "none", padding: "10px 24px calc(20px + env(safe-area-inset-bottom, 0px))", background: "#F6F5F4" }}>
        {status === "selection" ? (
          <>
          <button
            onClick={submit}
            disabled={pending || rows.length === 0 || !orderId}
            style={{
              width: "100%",
              height: 58,
              borderRadius: 30,
              background: colors.brand,
              color: "#fff",
              font: "700 16px var(--font)",
              boxShadow: "0 10px 24px rgba(23,19,28,.12)",
              opacity: pending || rows.length === 0 || !orderId ? 0.55 : 1,
            }}
          >
            {pending ? "Envoi…" : <>Envoyer au serveur&nbsp;•&nbsp;{price(subtotal)}</>}
          </button>

          {/* ---- LE PASSE-PLAT ------------------------------------------
              Proposé en second, discrètement — l'envoi direct reste le geste
              normal. Mais il devient MIS EN AVANT dès qu'un envoi a échoué :
              un envoi qui échoue, c'est précisément le symptôme d'un
              restaurant hors ligne, et c'est là que le QR est la seule voie
              qui reste pour atteindre la cuisine. */}
          {error && (
            <div style={{ marginTop: 12, padding: "11px 14px", borderRadius: 14, background: "#FFF4E8", border: "1px solid #F0DCBC", font: "600 12px/1.6 var(--font)", color: "#8A6A1F" }}>
              L&apos;envoi n&apos;est pas passé. Le restaurant est peut-être hors
              ligne : montrez votre commande au serveur, il la scannera.
            </div>
          )}
          <div style={{ marginTop: 10 }}>
            <PassePlatQr
              lignes={rows}
              tableLabel={tableLabel}
              note={note}
            />
          </div>
          </>
        ) : canPay ? (
          <button
            onClick={() => router.push("/paiement")}
            style={{ width: "100%", height: 58, borderRadius: 30, background: colors.brand, color: "#fff", border: "none", font: "700 16px var(--font)", boxShadow: "0 10px 24px rgba(23,19,28,.12)" }}
          >
            Passer au paiement&nbsp;•&nbsp;{price(subtotal)}
          </button>
        ) : awaitingSettle ? (
          /* Paiement déclenché : le client attend que le serveur vienne
             confirmer l'encaissement. On lui donne de quoi l'appeler plutôt
             que de le laisser devant un simple message d'attente. */
          <div style={{ display: "flex", flexDirection: "column", gap: 9 }}>
            <div
              style={{
                width: "100%",
                height: 54,
                borderRadius: 27,
                background: "#FDF0E3",
                color: "#C7841E",
                font: "700 14px var(--font)",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                gap: 8,
              }}
            >
              <Icon name="clock" size={16} color="#C7841E" strokeWidth={2} />
              En attente de confirmation du serveur
            </div>
            <button
              onClick={callServerNow}
              disabled={pending || called}
              style={{
                width: "100%",
                height: 48,
                borderRadius: 24,
                border: `1.5px solid ${colors.brand}`,
                background: called ? "#FFF4EE" : "#fff",
                color: colors.brand,
                font: "700 14px var(--font)",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                gap: 8,
                opacity: pending ? 0.6 : 1,
              }}
            >
              <Icon name="bell" size={16} color={colors.brand} strokeWidth={2} />
              {called ? "Serveur prévenu ✓" : "Appeler le serveur"}
            </button>
          </div>
        ) : (
          <div
            style={{
              width: "100%",
              height: 58,
              borderRadius: 30,
              background: "#EDEAE6",
              color: colors.inkMute,
              font: "600 14px var(--font)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              gap: 8,
            }}
          >
            <Icon name="clock" size={16} color={colors.inkMute} strokeWidth={2} />
            Paiement disponible une fois servi
          </div>
        )}

        {canCancel && (
          <button
            type="button"
            onClick={() => setCancelOpen(true)}
            disabled={pending}
            style={{
              width: "100%",
              height: 38,
              marginTop: 8,
              background: "none",
              color: "#C0453F",
              font: "600 13px var(--font)",
              opacity: pending ? 0.5 : 1,
            }}
          >
            Annuler ma commande
          </button>
        )}
      </div>

      {cancelOpen && (
        <CancelSheet
          late={cancelIsLate}
          pending={pending}
          onClose={() => setCancelOpen(false)}
          onConfirm={confirmCancel}
        />
      )}

      {/* Avis de visite — ouvert une fois l'encaissement CONFIRMÉ par le
          serveur. Refusé ou envoyé, on ne le repropose pas. */}
      {/* ---- Consigne d'UN plat (bouton « consigne » de sa ligne) -------- */}
      {/* ---- Commande « En ligne » : êtes-vous sur place ? -----------------
          Elle s'ouvre AVANT l'envoi, une seule fois, et laisse les deux
          chemins ouverts. Refuser l'envoi sans numéro ferait perdre la
          commande de quelqu'un qui est déjà assis dans la salle. */}
      {demandeTel && (
        <div
          role="dialog"
          aria-modal="true"
          onClick={() => setDemandeTel(false)}
          style={{ position: "fixed", inset: 0, zIndex: 96, background: "rgba(20,15,12,.5)", display: "flex", alignItems: "flex-end" }}
        >
          <div
            onClick={(e) => e.stopPropagation()}
            style={{ width: "100%", background: "#fff", borderRadius: "26px 26px 0 0", padding: "22px 24px calc(24px + env(safe-area-inset-bottom, 0px))", boxShadow: "0 -20px 50px rgba(23,19,28,.22)" }}
          >
            <div style={{ width: 42, height: 5, borderRadius: 3, background: "#E7E2DE", margin: "0 auto 18px" }} />
            <div style={{ font: "800 18px var(--font)", color: colors.ink }}>
              Êtes-vous au restaurant&nbsp;?
            </div>
            <div style={{ font: "400 13px/1.6 var(--font)", color: colors.inkMute, marginTop: 6 }}>
              Cette commande passe par le <b>lien en ligne</b> : le restaurant
              n&apos;a pas de table où vous trouver. Si vous n&apos;êtes pas sur
              place, laissez votre numéro — on vous rappelle pour confirmer
              votre commande et vous dire quand venir la chercher.
            </div>
            <input
              autoFocus
              type="tel"
              inputMode="tel"
              value={tel}
              onChange={(e) => setTel(e.target.value)}
              maxLength={40}
              placeholder="Votre numéro — ex. 20 123 456"
              aria-label="Votre numéro de téléphone"
              style={{ width: "100%", height: 52, marginTop: 16, borderRadius: 14, border: "1.5px solid #EDEAE6", padding: "0 14px", font: "600 15px var(--font)", fontFamily: "var(--font)", color: colors.ink, background: "#FBFAF8", outline: "none", boxSizing: "border-box" }}
            />
            {tel.trim() !== "" && !telValide && (
              <div style={{ font: "600 11.5px var(--font)", color: "#D64545", marginTop: 6 }}>
                Il manque des chiffres — un numéro en compte au moins huit.
              </div>
            )}
            <button
              type="button"
              onClick={() => envoyer(tel.trim())}
              disabled={!telValide || pending}
              style={{ width: "100%", height: 52, marginTop: 14, borderRadius: 26, background: colors.brand, color: "#fff", font: "700 15px var(--font)", opacity: !telValide || pending ? 0.5 : 1 }}
            >
              Envoyer avec mon numéro
            </button>
            <button
              type="button"
              onClick={() => envoyer()}
              disabled={pending}
              style={{ width: "100%", height: 46, marginTop: 8, background: "none", color: colors.inkMute, font: "600 13px var(--font)" }}
            >
              Je suis au restaurant · envoyer sans numéro
            </button>
          </div>
        </div>
      )}

      {noteFor && (
        <div
          role="dialog"
          aria-modal="true"
          onClick={() => setNoteFor(null)}
          style={{ position: "fixed", inset: 0, zIndex: 96, background: "rgba(20,15,12,.5)", display: "flex", alignItems: "flex-end" }}
        >
          <div
            onClick={(e) => e.stopPropagation()}
            style={{ width: "100%", background: "#fff", borderRadius: "26px 26px 0 0", padding: "22px 24px calc(24px + env(safe-area-inset-bottom, 0px))", boxShadow: "0 -20px 50px rgba(23,19,28,.22)" }}
          >
            <div style={{ width: 42, height: 5, borderRadius: 3, background: "#E7E2DE", margin: "0 auto 18px" }} />
            <div style={{ font: "800 18px var(--font)", color: colors.ink }}>Consigne pour ce plat</div>
            <div style={{ font: "400 13px/1.55 var(--font)", color: colors.inkMute, marginTop: 6 }}>
              {noteFor.name} — elle accompagne ce plat seul, pas toute la commande.
            </div>
            <textarea
              autoFocus
              value={draft}
              onChange={(e) => setDraft(e.target.value)}
              rows={3}
              maxLength={200}
              placeholder="Sans oignons, bien cuit, allergie…"
              style={{ width: "100%", marginTop: 14, borderRadius: 14, border: "1.5px solid #EDEAE6", padding: "12px 14px", font: "500 13.5px/1.5 var(--font)", fontFamily: "var(--font)", color: colors.ink, background: "#FBFAF8", outline: "none", resize: "vertical", boxSizing: "border-box" }}
            />
            <div style={{ display: "flex", gap: 10, marginTop: 14 }}>
              <button
                type="button"
                onClick={() => setNoteFor(null)}
                style={{ flex: 1, height: 48, borderRadius: 14, border: "1.5px solid #EDEAE6", background: "#fff", color: colors.inkMute, font: "700 14px var(--font)" }}
              >
                Annuler
              </button>
              <button
                type="button"
                onClick={saveComment}
                disabled={pending}
                style={{ flex: 1.4, height: 48, borderRadius: 14, background: colors.brand, color: "#fff", font: "700 14px var(--font)", opacity: pending ? 0.7 : 1 }}
              >
                Enregistrer
              </button>
            </div>
          </div>
        </div>
      )}

      {showReview && (
        <ReviewModal
          products={reviewLines}
          orderId={reviewOrderId}
          googleMapsUrl={googleMapsUrl}
          instagramUrl={instagramUrl}
          facebookUrl={facebookUrl}
          onClose={() => {
            setReviewDone(true);
            setShowReview(false);
          }}
          onDone={() => {
            setReviewDone(true);
            setShowReview(false);
            router.push("/menu?avis=1");
          }}
        />
      )}

    </div>
  );
}

/**
 * Feuille de confirmation d'annulation.
 *
 * Le motif alimente `orders.cancel_reason`, exploité par le back-office — mais
 * il n'est PAS bloquant : un client pressé, ou qui ne se reconnaît dans aucune
 * des propositions, se retrouvait devant un bouton grisé sans comprendre ce
 * qu'on attendait de lui. À défaut de choix, l'annulation est enregistrée en
 * « Autre raison ».
 */
function CancelSheet({
  late,
  pending,
  onClose,
  onConfirm,
}: {
  late: boolean;
  pending: boolean;
  onClose: () => void;
  onConfirm: (reason: string) => void;
}) {
  const [reason, setReason] = useState<string | null>(null);
  // Motif par défaut : le dernier de la liste, volontairement générique.
  const FALLBACK = CANCEL_REASONS[CANCEL_REASONS.length - 1];

  return (
    <div
      role="dialog"
      aria-modal="true"
      onClick={onClose}
      style={{ position: "fixed", inset: 0, zIndex: 96, background: "rgba(20,15,12,.5)", display: "flex", alignItems: "flex-end" }}
    >
      <div
        onClick={(e) => e.stopPropagation()}
        style={{ width: "100%", background: "#fff", borderRadius: "26px 26px 0 0", padding: "22px 24px calc(24px + env(safe-area-inset-bottom, 0px))", boxShadow: "0 -20px 50px rgba(23,19,28,.22)" }}
      >
        <div style={{ width: 42, height: 5, borderRadius: 3, background: "#E7E2DE", margin: "0 auto 18px" }} />

        <div style={{ font: "800 19px var(--font)", color: colors.ink }}>Annuler la commande ?</div>
        <div style={{ font: "400 13px/1.55 var(--font)", color: colors.inkMute, marginTop: 6 }}>
          {late
            ? "Votre commande est déjà en cuisine. Le serveur sera prévenu immédiatement — il se peut qu'elle vous soit facturée."
            : "Votre sélection sera supprimée. Vous pourrez en recommencer une à tout moment."}
        </div>

        <div style={{ display: "flex", flexDirection: "column", gap: 8, margin: "18px 0 4px" }}>
          {CANCEL_REASONS.map((r) => (
            <button
              key={r}
              type="button"
              onClick={() => setReason(r)}
              style={{
                textAlign: "left",
                padding: "13px 16px",
                borderRadius: 14,
                border: `1.5px solid ${reason === r ? "#C0453F" : "#EDEAE6"}`,
                background: reason === r ? "#FDF2F1" : "#fff",
                color: reason === r ? "#C0453F" : colors.ink,
                font: "600 13px var(--font)",
              }}
            >
              {r}
            </button>
          ))}
        </div>

        {!reason && (
          <div style={{ font: "500 11.5px/1.5 var(--font)", color: colors.inkMute, marginTop: 10 }}>
            Sans précision, l&apos;annulation sera enregistrée en «&nbsp;{FALLBACK}&nbsp;».
          </div>
        )}

        <div style={{ marginTop: 16, display: "flex", flexDirection: "column", gap: 10 }}>
          <button
            type="button"
            onClick={() => onConfirm(reason ?? FALLBACK)}
            disabled={pending}
            style={{
              height: 52,
              borderRadius: 26,
              background: "#C0453F",
              color: "#fff",
              font: "700 15px var(--font)",
              opacity: pending ? 0.5 : 1,
            }}
          >
            {pending ? "Annulation…" : "Confirmer l'annulation"}
          </button>
          <button
            type="button"
            onClick={onClose}
            style={{ height: 44, background: "none", color: colors.inkMute, font: "600 13px var(--font)" }}
          >
            Garder ma commande
          </button>
        </div>
      </div>
    </div>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
      <span style={{ font: "400 14px var(--font)", color: colors.inkMute }}>{label}</span>
      <span style={{ font: "600 14px var(--font)", color: colors.ink }}>{value}</span>
    </div>
  );
}
