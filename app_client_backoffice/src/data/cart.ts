import { cache } from "react";
import { createClient, getAuthUser } from "@/lib/supabase/server";
import { IMG, toWebp } from "./images";

/**
 * Lecture du panier / de la commande ACTIVE du client.
 *
 * Couvre tout le cycle tant que la commande n'est pas payée :
 *   selection            → panier éditable
 *   pending_confirmation → envoyée, le serveur arrive confirmer
 *   confirmed            → validée en salle, part en cuisine
 *   preparing            → en cuisine
 *   served               → servie ← SEUL moment où le paiement s'ouvre
 *
 * (`paid` clôt la commande : elle bascule dans l'historique, le panier
 * redevient vide.) Sans ce suivi complet, le client perdait la visibilité de
 * sa commande dès la confirmation du serveur.
 */

export type CartStatus =
  | "selection"
  | "pending_confirmation"
  | "confirmed"
  | "preparing"
  | "served";

export interface CartLine {
  id: string;
  slug: string | null;
  name: string;
  image: string;
  price: number;
  qty: number;
  options: string;
  /** État d'un ajout fait APRÈS confirmation (patch ajouts-a-valider.sql) :
   *  pending = attend la validation du serveur, rejected = refusé (motif
   *  transmis par notification). accepted pour tous les articles normaux. */
  itemStatus: "accepted" | "pending" | "rejected";
  /** Consigne libre du convive pour CE plat (patch order-item-client-note.sql). */
  comment: string;
}

/** Le serveur en charge de la table, tel que présenté au client. */
export interface CartServer {
  name: string;
  avatar: string;
}

export interface Cart {
  orderId: string;
  status: CartStatus;
  orderNumber: number | null;
  /** Numéro de table (« T6 » → « 6 »), vide si la commande n'en a pas. */
  tableLabel: string;
  /** Serveur assigné — `null` tant que personne n'a confirmé la commande. */
  server: CartServer | null;
  /** unpaid / partial / paid — `paid` = réglé, en attente de clôture serveur. */
  paymentStatus: string;
  /** Un règlement en espèces a été demandé : le serveur vient encaisser. */
  hasPendingPayment: boolean;
  /** Commentaire libre du client pour la cuisine (« sans oignons »…). */
  note: string;
  lines: CartLine[];
}

type CartItemRow = {
  id: string;
  product_name: string;
  unit_price: number | string;
  image_url: string | null;
  qty: number;
  note: string | null;
  product: { slug: string; tagline: string | null } | null;
};

/**
 * Nombre d'articles dans la commande en cours — juste le chiffre de la pastille
 * posée sur l'icône panier.
 *
 * Requête à part, et volontairement MINUSCULE : `getCart()` ramène le serveur
 * assigné, la table, les paiements en attente et les colonnes optionnelles de
 * chaque ligne. L'appeler depuis la coque, sur chaque écran client, pour
 * afficher un « 3 » aurait coûté cinq allers-retours Supabase par navigation.
 *
 * MÊME commande que `getCart()` : même filtre, même tri, même limite. Si les
 * deux divergeaient, la pastille annoncerait un nombre que la page panier ne
 * montrerait pas.
 *
 * `cache()` : la page panier et la coque partagent le rendu, une seule lecture.
 */
export const getCartCount = cache(async (): Promise<number> => {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) return 0;

  const { data: order } = await supabase
    .from("orders")
    .select("id")
    .eq("created_by", user.id)
    .in("status", ["selection", "pending_confirmation", "confirmed", "preparing", "served"])
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!order) return 0;

  const { data: lignes } = await supabase
    .from("order_items")
    .select("qty")
    .eq("order_id", order.id);

  return ((lignes ?? []) as { qty: number | null }[]).reduce(
    (total, l) => total + (Number(l.qty) || 0),
    0,
  );
});

export async function getCart(): Promise<Cart | null> {
  const supabase = await createClient();
  const user = await getAuthUser();
  if (!user) return null;

  const { data: order } = await supabase
    .from("orders")
    // `tables` et `servers` en jointure : le client veut savoir À QUELLE TABLE
    // il est assis et QUI s'occupe de lui — les deux questions qu'on se pose en
    // attendant. Chaîne écrite d'un seul tenant : concaténée, elle ne serait
    // plus une littérale et l'inférence de types de supabase-js décroche.
    .select(
      "id, status, order_number, payment_status, note, tables ( label ), servers ( profiles ( full_name, avatar_url ) )",
    )
    .eq("created_by", user.id)
    .in("status", [
      "selection",
      "pending_confirmation",
      "confirmed",
      "preparing",
      "served",
    ])
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!order) return null;

  const [{ data: items }, { data: pendingPayment }, statusById] = await Promise.all([
    supabase
      .from("order_items")
      .select("id, product_name, unit_price, image_url, qty, note, product:products(slug, tagline)")
      .eq("order_id", order.id)
      .order("created_at", { ascending: true }),
    // Espèces demandées, pas encore encaissées par le serveur.
    supabase
      .from("payments")
      .select("id")
      .eq("order_id", order.id)
      .eq("state", "pending")
      .limit(1)
      .maybeSingle(),
    // Lecture DÉFENSIVE des colonnes OPTIONNELLES d'order_items :
    // `item_status` (ajouts-a-valider.sql) et `client_note`
    // (order-item-client-note.sql). Requête séparée, et repli colonne par
    // colonne : un patch non joué ne doit pas vider tout le panier.
    (async () => {
      type Extra = { id: string; item_status?: string | null; client_note?: string | null };
      const map = new Map<string, { status: string | null; comment: string }>();
      let rows: Extra[] = [];
      const full = await supabase
        .from("order_items")
        .select("id, item_status, client_note")
        .eq("order_id", order.id);
      if (!full.error && full.data) {
        rows = full.data as unknown as Extra[];
      } else {
        const partial = await supabase
          .from("order_items")
          .select("id, item_status")
          .eq("order_id", order.id);
        if (!partial.error && partial.data) rows = partial.data as unknown as Extra[];
      }
      for (const r of rows)
        map.set(r.id, { status: r.item_status ?? null, comment: r.client_note ?? "" });
      return map;
    })(),
  ]);

  // Les jointures PostgREST arrivent en `unknown` : on les relit une fois,
  // proprement, plutôt que d'éparpiller des conversions dans le rendu.
  const joined = order as unknown as {
    tables: { label: string | null } | null;
    servers: { profiles: { full_name: string | null; avatar_url: string | null } | null } | null;
  };
  const serverProfile = joined.servers?.profiles ?? null;

  return {
    orderId: order.id,
    status: order.status as CartStatus,
    orderNumber: order.order_number,
    tableLabel: (joined.tables?.label ?? "").replace(/^T/i, ""),
    server: serverProfile?.full_name
      ? {
          name: serverProfile.full_name,
          avatar: toWebp(serverProfile.avatar_url ?? IMG.avatarMan),
        }
      : null,
    paymentStatus: (order.payment_status as string) ?? "unpaid",
    hasPendingPayment: !!pendingPayment,
    note: ((order as { note?: string | null }).note ?? "") as string,
    lines: ((items ?? []) as unknown as CartItemRow[]).map((row) => ({
      id: row.id,
      slug: row.product?.slug ?? null,
      name: row.product_name,
      image: toWebp(row.image_url ?? IMG.hero),
      price: Number(row.unit_price),
      qty: row.qty,
      options: row.note ?? row.product?.tagline ?? "Portion normale",
      itemStatus: (statusById.get(row.id)?.status ?? "accepted") as CartLine["itemStatus"],
      comment: statusById.get(row.id)?.comment ?? "",
    })),
  };
}
