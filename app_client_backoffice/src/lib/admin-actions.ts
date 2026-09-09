"use server";

import { revalidatePath, updateTag } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { getOwner, getOwnerScope, getOrderWorkflowFor, readyToCash, STAGE_ORDER } from "@/data/admin";
import { menuTag } from "@/data/categories";
import { restaurantTag } from "@/data/restaurant";
import { REMOTE_TABLE_LABEL } from "@/lib/qr-config";

/**
 * Actions serveur du back-office owner. Toutes les écritures passent par le
 * client Supabase SSR (clé anon + JWT owner) : la RLS garantit le scoping par
 * restaurant, et les triggers SQL (enforce_order_transition, etc.) restent le
 * filet de sécurité final — rien ici ne peut court-circuiter le cycle des
 * 6 statuts de commande.
 */

export type ActionState = { error?: string; success?: string };

const slugify = (s: string) =>
  s
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/(^-|-$)/g, "");

// ---------------------------------------------------------------------------
// Commandes — avancement du cycle de vie + encaissement espèces
// ---------------------------------------------------------------------------

/**
 * Réponse de la DIRECTION à un client, dans son fil ouvert depuis le profil
 * du restaurant. La RLS fait l'arbitrage (`is_owner_of` sur chat_threads) :
 * on ne peut écrire que dans un fil de son propre restaurant.
 */
export async function replyToClient(formData: FormData): Promise<void> {
  const threadId = String(formData.get("threadId") ?? "");
  const body = String(formData.get("body") ?? "").trim();
  if (!threadId || !body) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const { error } = await supabase
    .from("chat_messages")
    .insert({ thread_id: threadId, sender_id: owner.userId, body: body.slice(0, 2000) });
  if (error) throw new Error(`Envoi impossible : ${error.message}`);

  revalidatePath("/admin/messages");
}

/** confirmed → preparing → served. Le trigger SQL rejette tout saut d'étape. */
export async function advanceOrder(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const next = String(formData.get("next") ?? "");
  if (!id || !["preparing", "served"].includes(next)) return;

  const supabase = await createClient();
  // Plus de getOwnerScope() ici : il coûtait DEUX allers-retours séquentiels
  // (auth.getUser() vers Supabase Auth puis select restaurants), soit
  // 400-700 ms par clic, pour une information dont la RLS n'a pas besoin —
  // les policies owner filtrent déjà sur owner_id = auth.uid().
  // `select("id")` sert de contrôle : 0 ligne = commande hors périmètre.
  const { data: current, error: readError } = await supabase
    .from("orders")
    .select("id, status")
    .eq("id", id)
    .maybeSingle();
  if (readError) throw new Error(`Changement de statut impossible : ${readError.message}`);
  if (!current) throw new Error("Commande introuvable pour ce restaurant.");

  // Le bouton vise l'étape suivante VISIBLE ; les étapes retirées sont
  // franchies ici, une par une. Le trigger `enforce_order_transition` refuse
  // tout saut, et chaque horodatage (`preparing_at`, `served_at`) reste
  // renseigné — les temps moyens du dashboard restent comparables d'un
  // restaurant à l'autre.
  const from = STAGE_ORDER.indexOf(current.status as (typeof STAGE_ORDER)[number]);
  const to = STAGE_ORDER.indexOf(next as (typeof STAGE_ORDER)[number]);
  if (from < 0 || to <= from) return; // déjà passée, ou transition illégale

  let updated: { id: string } | null = null;
  for (const etape of STAGE_ORDER.slice(from + 1, to + 1)) {
    const { data, error } = await supabase
      .from("orders")
      .update({ status: etape })
      .eq("id", id)
      .select("id")
      .maybeSingle();
    if (error) throw new Error(`Changement de statut impossible : ${error.message}`);
    updated = data;
  }
  if (!updated) throw new Error("Commande introuvable pour ce restaurant.");

  revalidatePath("/admin/tables");
  revalidatePath("/admin");
  // Le journal (/admin/commandes) porte désormais les mêmes boutons : sans
  // cette révocation, la commande y gardait son ancien statut jusqu'au
  // rechargement suivant.
  revalidatePath("/admin/commandes");
}

export async function cancelOrder(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  // Même allègement que advanceOrder : la RLS remplace le cadrage explicite.
  const { data: updated, error } = await supabase
    .from("orders")
    .update({ status: "cancelled" })
    .eq("id", id)
    .select("id")
    .maybeSingle();
  if (error) throw new Error(`Annulation impossible : ${error.message}`);
  if (!updated) throw new Error("Commande introuvable pour ce restaurant.");

  revalidatePath("/admin/tables");
  revalidatePath("/admin");
  revalidatePath("/admin/commandes");
}

/**
 * Encaissement en fin de repas (espèces) : enregistre un paiement `cash`
 * pour le restant dû, puis passe la commande servie → payée.
 */
export async function settleCashOrder(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();

  const { data: order } = await supabase
    .from("orders")
    // restaurant_id lu ICI plutôt que via getOwnerScope() : la ligne est déjà
    // chargée et la RLS l'a déjà filtrée — deux allers-retours économisés.
    .select("restaurant_id, total_amount, status, payments ( amount, state )")
    .eq("id", id)
    .maybeSingle();
  if (!order) throw new Error("Commande introuvable.");

  if (order.status !== "served") {
    // Restaurant dont les étapes intermédiaires ont été retirées : on les
    // franchit ici, à l'encaissement. Le cycle en base reste complet —
    // `enforce_order_transition` refuse les sauts, et les horodatages
    // (`preparing_at`, `served_at`) restent renseignés, donc les temps moyens
    // du dashboard restent comparables d'un restaurant à l'autre.
    const workflow = await getOrderWorkflowFor(order.restaurant_id as string);
    if (!readyToCash(order.status as string, workflow))
      throw new Error("Cette commande n'est pas encore prête à être encaissée.");

    const from = STAGE_ORDER.indexOf(order.status as (typeof STAGE_ORDER)[number]);
    for (const etape of STAGE_ORDER.slice(from + 1, STAGE_ORDER.indexOf("served") + 1)) {
      const { error: stepError } = await supabase
        .from("orders")
        .update({ status: etape })
        .eq("id", id);
      if (stepError)
        throw new Error(`Clôture de la commande impossible : ${stepError.message}`);
    }
  }

  const paid = ((order.payments ?? []) as { amount: number | string; state: string }[])
    .filter((p) => p.state === "succeeded")
    .reduce((s, p) => s + Number(p.amount), 0);
  const remaining = Math.max(0, Number(order.total_amount) - paid);

  if (remaining > 0) {
    const { error: payError } = await supabase.from("payments").insert({
      order_id: id,
      restaurant_id: order.restaurant_id,
      provider: "cash",
      state: "succeeded",
      amount: remaining,
      settled_at: new Date().toISOString(),
    });
    if (payError) throw new Error(`Enregistrement du paiement impossible : ${payError.message}`);
  }

  const { error } = await supabase
    .from("orders")
    .update({ status: "paid" })
    .eq("id", id);
  if (error) throw new Error(`Clôture de la commande impossible : ${error.message}`);

  revalidatePath("/admin/tables");
  revalidatePath("/admin");
  revalidatePath("/admin/commandes");
}

// ---------------------------------------------------------------------------
// Tables — création, QR, désactivation
// ---------------------------------------------------------------------------

export async function createTable(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const label = String(formData.get("label") ?? "").trim();
  if (!label) return { error: "Le nom de la table est requis (ex. T7)." };

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const { error } = await supabase
    .from("tables")
    .insert({ restaurant_id: owner.restaurantId, label });
  if (error)
    return {
      error: error.code === "23505" ? `La table « ${label} » existe déjà.` : error.message,
    };

  revalidatePath("/admin/tables");
  return { success: `Table ${label} créée — son QR code est prêt.` };
}

/**
 * Création en série : « T » + 1 → 6 crée T1…T6 d'un coup. Les labels déjà
 * existants sont ignorés (upsert ignoreDuplicates) — on peut compléter une
 * salle sans erreur.
 */
export async function createTableSeries(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const prefix = String(formData.get("prefix") ?? "T").trim() || "T";
  const from = Number(formData.get("from") ?? 1);
  const to = Number(formData.get("to") ?? 1);

  if (!Number.isInteger(from) || !Number.isInteger(to) || from < 1 || to < from)
    return { error: "Plage invalide — le premier numéro doit être ≤ au dernier." };
  if (to - from + 1 > 50) return { error: "Maximum 50 tables par série." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const rows = [];
  for (let n = from; n <= to; n++)
    rows.push({ restaurant_id: owner.restaurantId, label: `${prefix}${n}` });

  const { error } = await supabase
    .from("tables")
    .upsert(rows, { onConflict: "restaurant_id,label", ignoreDuplicates: true });
  if (error) return { error: error.message };

  revalidatePath("/admin/tables");
  return { success: `Tables ${prefix}${from} → ${prefix}${to} créées — QR codes prêts.` };
}

/**
 * Crée (si besoin) la table « En ligne » — table virtuelle dont le lien de
 * menu est partagé sans QR physique — puis ouvre la fenêtre de partage.
 * Idempotent : si la table existe déjà, l'upsert est ignoré et on ouvre
 * directement.
 */
export async function createRemoteTable(): Promise<void> {
  const supabase = await createClient();
  const owner = await getOwnerScope();
  // Migration douce : une table créée sous l'ancien nom « Distant » est
  // renommée plutôt que doublée.
  await supabase
    .from("tables")
    .update({ label: REMOTE_TABLE_LABEL })
    .eq("restaurant_id", owner.restaurantId)
    .eq("label", "Distant");
  const { error } = await supabase
    .from("tables")
    .upsert(
      { restaurant_id: owner.restaurantId, label: REMOTE_TABLE_LABEL },
      { onConflict: "restaurant_id,label", ignoreDuplicates: true },
    );
  if (error) throw new Error(`Création de la table en ligne impossible : ${error.message}`);

  revalidatePath("/admin/tables");
  redirect("/admin/tables?partage=1");
}

/** Réserve / libère une table (état manuel, indépendant des commandes). */
export async function toggleTableReserved(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const reserved = String(formData.get("reserved") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  await supabase
    .from("tables")
    .update({ is_reserved: reserved })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);

  revalidatePath("/admin/tables");
}

/** Régénère le jeton QR : l'ancien QR imprimé devient immédiatement invalide. */
export async function regenerateQr(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const { error } = await supabase
    .from("tables")
    .update({ qr_token: crypto.randomUUID() })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) throw new Error(`Régénération du QR impossible : ${error.message}`);

  revalidatePath("/admin/tables");
}

/** Supprime la table ; si elle a un historique de commandes, on la désactive. */
export async function removeTable(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const { error } = await supabase
    .from("tables")
    .delete()
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) {
    // 23503 : commandes rattachées → désactivation au lieu de suppression.
    await supabase
      .from("tables")
      .update({ is_active: false })
      .eq("id", id)
      .eq("restaurant_id", owner.restaurantId);
  }

  revalidatePath("/admin/tables");
}

// ---------------------------------------------------------------------------
// Menu — catégories & produits
// ---------------------------------------------------------------------------

/** Photo de catégorie : URL directe ou fichier uploadé vers Storage. */
async function resolveCategoryImage(
  supabase: Awaited<ReturnType<typeof createClient>>,
  restaurantId: string,
  name: string,
  formData: FormData,
): Promise<{ imageUrl: string | null; error?: string }> {
  let imageUrl = String(formData.get("imageUrl") ?? "").trim();
  const imageFile = formData.get("imageFile");

  if (imageFile instanceof File && imageFile.size > 0) {
    if (imageFile.size > 5 * 1024 * 1024) return { imageUrl: null, error: "Photo trop lourde (max 5 Mo)." };
    const ext = (imageFile.name.split(".").pop() || "jpg").toLowerCase();
    const path = `${restaurantId}/cat-${slugify(name)}-${Date.now()}.${ext}`;
    const { error: upError } = await supabase.storage
      .from("product-media")
      .upload(path, imageFile, { contentType: imageFile.type || "image/jpeg" });
    if (upError) return { imageUrl: null, error: `Upload de la photo impossible : ${upError.message}` };
    imageUrl = supabase.storage.from("product-media").getPublicUrl(path).data.publicUrl;
  }

  return { imageUrl: imageUrl || null };
}

export async function createCategory(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const name = String(formData.get("name") ?? "").trim();
  const emoji = String(formData.get("emoji") ?? "").trim() || null;
  if (!name) return { error: "Le nom de la catégorie est requis." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const image = await resolveCategoryImage(supabase, owner.restaurantId, name, formData);
  if (image.error) return { error: image.error };

  const { data: last } = await supabase
    .from("categories")
    .select("sort_order")
    .eq("restaurant_id", owner.restaurantId)
    .order("sort_order", { ascending: false })
    .limit(1)
    .maybeSingle();

  const { error } = await supabase.from("categories").insert({
    restaurant_id: owner.restaurantId,
    name,
    emoji,
    image_url: image.imageUrl,
    slug: slugify(name),
    sort_order: (last?.sort_order ?? 0) + 1,
  });
  if (error)
    return {
      error: error.code === "23505" ? `La catégorie « ${name} » existe déjà.` : error.message,
    };

  revalidatePath("/admin/menu");
  // L'app client sert les catégories depuis le cache de données Next → toute
  // modification du menu doit révoquer le tag pour être visible immédiatement.
  updateTag(menuTag(owner.restaurantId));
  return { success: `Catégorie « ${name} » créée.` };
}

/** Mise à jour d'une catégorie (nom, emoji, photo) — le slug ne bouge pas
 *  pour ne pas casser les liens /categorie/<slug> de l'app client. */
export async function updateCategory(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const id = String(formData.get("id") ?? "");
  const name = String(formData.get("name") ?? "").trim();
  const emoji = String(formData.get("emoji") ?? "").trim() || null;
  if (!id) return { error: "Catégorie manquante." };
  if (!name) return { error: "Le nom de la catégorie est requis." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const image = await resolveCategoryImage(supabase, owner.restaurantId, name, formData);
  if (image.error) return { error: image.error };

  const { error } = await supabase
    .from("categories")
    .update({ name, emoji, image_url: image.imageUrl })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) return { error: error.message };

  revalidatePath("/admin/menu");
  // L'app client sert les catégories depuis le cache de données Next → toute
  // modification du menu doit révoquer le tag pour être visible immédiatement.
  updateTag(menuTag(owner.restaurantId));
  return { success: "Catégorie mise à jour." };
}

/**
 * Enregistre l'ORDRE COMPLET des catégories, tel que l'owner vient de le poser
 * en les faisant glisser.
 *
 * Elle remplace l'ancien « un cran par clic » : réordonner une carte de vingt
 * catégories demandait autant d'allers-retours que de crans à franchir, chacun
 * avec son rechargement. Ici, un seul appel — le geste est déjà terminé à
 * l'écran quand la requête part.
 *
 * On n'écrit QUE les lignes dont le rang change : sur une carte de trente-cinq
 * catégories, déplacer la dernière d'un cran n'en touche que deux.
 *
 * Les identifiants inconnus sont ignorés et les manquants conservent leur
 * place : une liste envoyée depuis un onglet resté ouvert pendant qu'une
 * catégorie était créée ailleurs ne peut pas en faire disparaître une.
 */
export async function reorderCategories(formData: FormData): Promise<void> {
  const voulu = String(formData.get("ids") ?? "")
    .split(",")
    .map((v) => v.trim())
    .filter(Boolean);
  if (voulu.length < 2) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: rows } = await supabase
    .from("categories")
    .select("id, sort_order")
    .eq("restaurant_id", owner.restaurantId)
    // Départage stable des ex æquo : sans ce second critère, l'ordre lu
    // pourrait changer d'un appel à l'autre.
    .order("sort_order")
    .order("id");

  const actuel = (rows ?? []) as { id: string; sort_order: number | null }[];
  const connus = new Set(actuel.map((c) => c.id));

  // L'ordre voulu d'abord, puis ce que l'appelant ne connaissait pas — à la
  // fin, dans leur ordre actuel.
  const ordonne = [
    ...voulu.filter((id) => connus.has(id)),
    ...actuel.map((c) => c.id).filter((id) => !voulu.includes(id)),
  ];

  const rangActuel = new Map(actuel.map((c) => [c.id, c.sort_order ?? 0]));
  const aEcrire = ordonne
    .map((id, rang) => ({ id, rang }))
    .filter(({ id, rang }) => rangActuel.get(id) !== rang);
  if (aEcrire.length === 0) return;

  await Promise.all(
    aEcrire.map(({ id, rang }) =>
      supabase
        .from("categories")
        .update({ sort_order: rang })
        .eq("id", id)
        .eq("restaurant_id", owner.restaurantId),
    ),
  );

  revalidatePath("/admin/menu");
  updateTag(menuTag(owner.restaurantId));
}

/**
 * Supprime une catégorie. Ses produits NE SONT PAS supprimés : la clé étrangère
 * est `on delete set null`, ils se retrouvent simplement sans catégorie et
 * restent modifiables depuis « Tout le menu ». Le compte de produits concernés
 * est affiché à la confirmation côté back-office.
 */
export async function deleteCategory(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  await supabase.from("categories").delete().eq("id", id).eq("restaurant_id", owner.restaurantId);

  revalidatePath("/admin/menu");
  // L'app client sert les catégories depuis le cache de données Next → toute
  // modification du menu doit révoquer le tag pour être visible immédiatement.
  updateTag(menuTag(owner.restaurantId));
  redirect("/admin/menu");
}

/**
 * Met une catégorie en sommeil, ou la réveille.
 *
 * Une catégorie inactive DISPARAÎT du menu du convive — avec ses produits — mais
 * rien n'est supprimé : la carte d'été se range en octobre et revient en juin,
 * sans retoucher les 30 fiches produits une par une.
 *
 * Côté back-office elle reste visible, grisée : c'est le seul endroit d'où on
 * peut la faire revenir.
 */
export async function toggleCategoryActive(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const active = String(formData.get("active") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const { data: updated, error } = await supabase
    .from("categories")
    .update({ is_active: active })
    .eq("id", id)
    .select("restaurant_id")
    .maybeSingle();
  if (error) throw new Error(`Modification impossible : ${error.message}`);
  if (!updated) throw new Error("Catégorie introuvable pour ce restaurant.");

  revalidatePath("/admin/menu");
  // Le menu du client est servi depuis le cache de données Next : sans cette
  // révocation, la catégorie resterait visible jusqu'à 5 minutes.
  updateTag(menuTag(updated.restaurant_id as string));
}

const PHOTO_MAX = 5 * 1024 * 1024; // 5 Mo
const VIDEO_MAX = 50 * 1024 * 1024; // 50 Mo

/**
 * Téléverse une liste de fichiers dans le bucket public `product-media` et
 * renvoie leurs URLs publiques. S'arrête à la première erreur (taille ou
 * upload) en renvoyant un message propre.
 */
async function uploadProductFiles(
  supabase: Awaited<ReturnType<typeof createClient>>,
  restaurantId: string,
  slugBase: string,
  files: File[],
  kind: "photo" | "video",
): Promise<{ urls: string[]; error?: string }> {
  const isVideo = kind === "video";
  const max = isVideo ? VIDEO_MAX : PHOTO_MAX;
  const urls: string[] = [];

  for (const file of files) {
    if (file.size > max)
      return {
        urls,
        error: isVideo ? "Une vidéo dépasse la limite de 50 Mo." : "Une photo dépasse la limite de 5 Mo.",
      };
    const ext = (file.name.split(".").pop() || (isVideo ? "mp4" : "jpg")).toLowerCase();
    const path = `${restaurantId}/${slugBase}-${kind}-${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 8)}.${ext}`;
    const { error } = await supabase.storage
      .from("product-media")
      .upload(path, file, { contentType: file.type || (isVideo ? "video/mp4" : "image/jpeg") });
    if (error)
      return { urls, error: `Upload ${isVideo ? "de la vidéo" : "de la photo"} impossible : ${error.message}` };
    urls.push(supabase.storage.from("product-media").getPublicUrl(path).data.publicUrl);
  }

  return { urls };
}

/** Fichiers non vides d'un champ multiple (`formData.getAll`). */
const filesFrom = (values: FormDataEntryValue[]): File[] =>
  values.filter((v): v is File => v instanceof File && v.size > 0);

/** URLs non vides d'un champ répétable. */
const urlsFrom = (values: FormDataEntryValue[]): string[] =>
  values.map((v) => String(v).trim()).filter(Boolean);

/** Colonne SQL absente (ex. `videos` avant application du patch product-media.sql). */
// Colonne absente (patch SQL non appliqué) : 42703 = Postgres, PGRST204 =
// PostgREST (colonne inconnue du cache de schéma dans un payload d'update).
const isUndefinedColumn = (e: { code?: string; message?: string } | null): boolean =>
  !!e &&
  (e.code === "42703" ||
    e.code === "PGRST204" ||
    /column .* does not exist/i.test(e.message ?? "") ||
    /could not find the .* column/i.test(e.message ?? ""));

export type SupplementBulkState = { error?: string; ok?: string };

/**
 * Propage des suppléments à TOUS les produits d'une catégorie.
 *
 * « Sauce harissa · 1,000 » vaut pour les douze pizzas de la carte : le poser
 * douze fois à la main, c'est douze occasions d'écrire un prix différent — et
 * c'est le genre de tâche qu'un restaurateur ne fait jamais deux fois avant
 * d'abandonner la fonctionnalité.
 *
 * FUSION, jamais remplacement : les suppléments déjà posés sur un plat sont
 * conservés ; un supplément de même nom (à la casse et aux espaces près) voit
 * seulement son PRIX aligné. Un plat qui a déjà « Nutella » à 1,500 passe donc
 * au nouveau tarif au lieu de se retrouver avec deux lignes Nutella.
 *
 * Écritures en PARALLÈLE : une catégorie de vingt plats, ce sont vingt
 * aller-retours de 150 ms — trois secondes en série, deux cents millisecondes
 * ensemble.
 */
export async function applySupplementsToCategory(
  categoryId: string,
  supplements: { name: string; price: number }[],
): Promise<SupplementBulkState> {
  const propres = supplements
    .map((s) => ({ name: s.name.trim(), price: Number(s.price) || 0 }))
    .filter((s) => s.name);
  if (!categoryId) return { error: "Choisissez d'abord une catégorie." };
  if (!propres.length) return { error: "Aucun supplément à appliquer." };

  const supabase = await createClient();

  // La catégorie donne le restaurant — nécessaire pour révoquer le bon cache.
  // La RLS fait le reste : un owner ne voit que ses propres catégories.
  const { data: categorie } = await supabase
    .from("categories")
    .select("id, name, restaurant_id")
    .eq("id", categoryId)
    .maybeSingle();
  if (!categorie) return { error: "Catégorie introuvable." };

  const { data: produits, error } = await supabase
    .from("products")
    .select("id, supplements")
    .eq("category_id", categoryId);

  if (error) {
    // 42703 : la colonne n'existe pas — patch supabase/product-supplements.sql
    // pas encore joué. On le dit, plutôt que d'échouer sans raison lisible.
    if (error.code === "42703")
      return {
        error:
          "Les suppléments ne sont pas encore activés en base " +
          "(patch product-supplements.sql à exécuter).",
      };
    return { error: error.message };
  }

  const lignes = (produits ?? []) as {
    id: string;
    supplements: { name: string; price: number }[] | null;
  }[];
  if (!lignes.length) return { error: "Cette catégorie ne contient aucun produit." };

  const cle = (n: string) => n.trim().toLowerCase();

  const resultats = await Promise.all(
    lignes.map(async (p) => {
      const existants = (p.supplements ?? []).filter(
        (s) => s && typeof s.name === "string" && s.name.trim(),
      );
      const parCle = new Map(existants.map((s) => [cle(s.name), s]));
      let change = false;

      for (const s of propres) {
        const deja = parCle.get(cle(s.name));
        if (!deja) {
          parCle.set(cle(s.name), s);
          change = true;
        } else if (Number(deja.price) !== s.price) {
          parCle.set(cle(s.name), { name: deja.name, price: s.price });
          change = true;
        }
      }

      // Rien à écrire : ce plat avait déjà exactement ces suppléments.
      if (!change) return "inchange" as const;

      const { error: err } = await supabase
        .from("products")
        .update({ supplements: [...parCle.values()] })
        .eq("id", p.id);
      return err ? ("echec" as const) : ("modifie" as const);
    }),
  );

  const modifies = resultats.filter((r) => r === "modifie").length;
  const echecs = resultats.filter((r) => r === "echec").length;

  updateTag(menuTag(categorie.restaurant_id as string));
  revalidatePath("/admin/menu");

  if (echecs && !modifies) return { error: "Aucun plat n'a pu être mis à jour." };

  const quoi =
    propres.length === 1
      ? `« ${propres[0].name} »`
      : `${propres.length} suppléments`;
  const ou = `« ${categorie.name as string} »`;
  return {
    ok: modifies
      ? `${quoi} appliqué${propres.length > 1 ? "s" : ""} à ${modifies} plat${modifies > 1 ? "s" : ""} de ${ou}.` +
        (echecs ? ` ${echecs} refusé${echecs > 1 ? "s" : ""}.` : "")
      : `Tous les plats de ${ou} avaient déjà ${quoi}.`,
  };
}

/**
 * Création / mise à jour d'un produit. Règle métier (CLAUDE.md) : un produit ne
 * peut exister sans photo de couverture — URL ou fichier uploadé vers Storage.
 * Gère plusieurs photos (gallery[]) et plusieurs vidéos (videos[]), chacune par
 * URL ou upload. Dégradation gracieuse si la colonne `videos` n'existe pas
 * encore (patch supabase/product-media.sql non appliqué) : on retombe sur la
 * seule vidéo principale (video_url) et on prévient l'owner.
 */
export async function saveProduct(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const id = String(formData.get("id") ?? "");
  const name = String(formData.get("name") ?? "").trim();
  const priceRaw = String(formData.get("price") ?? "").replace(",", ".");
  const price = Number(priceRaw);
  const promoRaw = String(formData.get("promoPrice") ?? "").trim().replace(",", ".");
  const promoPrice = promoRaw ? Number(promoRaw) : null;
  // TVA : VIDE = le produit suit le taux du restaurant. C'est le cas normal —
  // on ne renseigne ce champ que pour l'exception.
  const tvaRaw = String(formData.get("tvaTaux") ?? "").trim().replace(",", ".");
  const tvaTaux = tvaRaw ? Number(tvaRaw) : null;
  const categoryId = String(formData.get("categoryId") ?? "") || null;
  const tagline = String(formData.get("tagline") ?? "").trim() || null;
  const description = String(formData.get("description") ?? "").trim() || null;
  // Ingrédients : saisie « tomate, oignon, harissa » → text[].
  const ingredients = String(formData.get("ingredients") ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
  // Types au choix (« Fraise, Chocolat, Oréo ») : le client devra en choisir
  // un avant d'ajouter au panier (patch supabase/product-variants.sql).
  const variants = String(formData.get("variants") ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
  // Suppléments « Nutella:2, Fromage:1.5, Amandes » → [{name, price}].
  // Sans prix (ou prix illisible) = offert (0). Les prix négatifs sont
  // ramenés à 0 — un supplément ne fait pas de remise.
  const supplements = String(formData.get("supplements") ?? "")
    .split(",")
    .map((part) => {
      const [rawName, rawPrice] = part.split(":");
      const name = (rawName ?? "").trim();
      const price = Math.max(0, Number(String(rawPrice ?? "").replace(",", ".")) || 0);
      return name ? { name, price } : null;
    })
    .filter((x): x is { name: string; price: number } => x !== null);
  // Badge promo : présent → le produit rejoint l'offre « À la une » côté client.
  let badge = String(formData.get("badge") ?? "").trim() || null;

  // Médias : couverture (unique) + photos (gallery[]) + vidéos (videos[]).
  let imageUrl = String(formData.get("imageUrl") ?? "").trim();
  const imageFile = formData.get("imageFile");
  const galleryUrls = urlsFrom(formData.getAll("galleryUrl"));
  const galleryFiles = filesFrom(formData.getAll("galleryFiles"));
  const videoUrls = urlsFrom(formData.getAll("videoUrl"));
  const videoFiles = filesFrom(formData.getAll("videoFiles"));

  if (!name) return { error: "Le nom du produit est requis." };
  if (!Number.isFinite(price) || price < 0) return { error: "Prix invalide." };
  if (promoPrice !== null && (!Number.isFinite(promoPrice) || promoPrice < 0))
    return { error: "Prix promo invalide." };
  if (promoPrice !== null && promoPrice >= price)
    return { error: "Le prix promo doit être inférieur au prix normal." };
  if (tvaTaux !== null && (!Number.isFinite(tvaTaux) || tvaTaux < 0 || tvaTaux > 100))
    return { error: "Taux de TVA invalide — indiquez un pourcentage, par exemple 19." };
  // Un prix promo sans badge → badge « -X% » automatique : le produit apparaît
  // aussitôt dans « À la une » / la page Offres de l'app client.
  //
  // Un badge « -27% » DÉJÀ POSÉ est recalculé quand on change le prix d'offre :
  // il a été généré ici, pas écrit par l'owner, et laisser l'ancien
  // pourcentage à côté du nouveau prix afficherait une remise fausse en salle.
  // Un badge rédigé à la main (« Menu du jour ») n'est jamais touché.
  const badgeAutomatique = /^-\d+\s*%$/.test(badge ?? "");
  if (promoPrice !== null && (!badge || badgeAutomatique))
    badge = `-${Math.round((1 - promoPrice / price) * 100)}%`;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const slugBase = slugify(name) || "produit";

  // 1. Couverture — upload si un fichier est fourni (remplace l'URL saisie).
  if (imageFile instanceof File && imageFile.size > 0) {
    const cover = await uploadProductFiles(supabase, owner.restaurantId, slugBase, [imageFile], "photo");
    if (cover.error) return { error: cover.error };
    imageUrl = cover.urls[0] ?? imageUrl;
  }
  if (!imageUrl)
    return { error: "Une photo de couverture est obligatoire pour publier un produit (règle Guesto)." };

  // 2. Photos additionnelles → gallery[] (URLs saisies + fichiers uploadés).
  const galleryUpload = await uploadProductFiles(supabase, owner.restaurantId, slugBase, galleryFiles, "photo");
  if (galleryUpload.error) return { error: galleryUpload.error };
  const gallery = [...galleryUrls, ...galleryUpload.urls];

  // 3. Vidéos → videos[] (URLs saisies + fichiers uploadés).
  const videoUpload = await uploadProductFiles(supabase, owner.restaurantId, slugBase, videoFiles, "video");
  if (videoUpload.error) return { error: videoUpload.error };
  const videos = [...videoUrls, ...videoUpload.urls];
  // video_url (legacy) = 1re vidéo : reste visible même sans le patch / sans
  // rafraîchir la vue menu_products.
  const videoUrl = videos[0] ?? null;

  const fields = {
    name,
    price,
    promo_price: promoPrice,
    category_id: categoryId,
    tagline,
    description,
    video_url: videoUrl,
    videos,
    image_url: imageUrl,
    gallery,
    ingredients,
    variants: variants.length ? variants : null,
    supplements: supplements.length ? supplements : null,
    badge,
    tva_taux: tvaTaux,
  };

  let patchMissing = false;

  if (id) {
    const run = (payload: Record<string, unknown>) =>
      supabase.from("products").update(payload).eq("id", id).eq("restaurant_id", owner.restaurantId);
    let { error } = await run(fields);
    if (isUndefinedColumn(error)) {
      // Colonne `videos` absente → on enregistre sans elle (video_url conservé).
      patchMissing = true;
      const {
        videos: _drop,
        variants: _drop2,
        supplements: _drop3,
        tva_taux: _drop4,
        ...legacy
      } = fields;
      ({ error } = await run(legacy));
    }
    if (error) return { error: error.message };
  } else {
    let slug = slugBase;
    let payload: Record<string, unknown> = { ...fields };
    const run = () =>
      supabase.from("products").insert({ restaurant_id: owner.restaurantId, slug, ...payload });
    let { error } = await run();
    if (isUndefinedColumn(error)) {
      patchMissing = true;
      const {
        videos: _drop,
        variants: _drop2,
        supplements: _drop3,
        tva_taux: _drop4,
        ...legacy
      } = payload as typeof fields;
      payload = legacy;
      ({ error } = await run());
    }
    if (error?.code === "23505") {
      // Slug déjà pris → suffixe.
      slug = `${slug}-${Date.now() % 10000}`;
      ({ error } = await run());
    }
    if (error) return { error: error.message };
  }

  revalidatePath("/admin/menu");
  // L'app client sert les catégories depuis le cache de données Next → toute
  // modification du menu doit révoquer le tag pour être visible immédiatement.
  updateTag(menuTag(owner.restaurantId));
  const done = id ? "Produit mis à jour." : `« ${name} » ajouté au menu.`;
  return {
    success: patchMissing
      ? `${done} ⚠ Vidéos multiples non enregistrées : exécutez le patch SQL supabase/product-media.sql, puis ré-enregistrez.`
      : done,
  };
}

/**
 * Pourquoi ces actions n'appellent PLUS `getOwnerScope()`.
 *
 * Il coûtait DEUX allers-retours séquentiels avant même de commencer :
 * `auth.getUser()` interroge le serveur Auth par le réseau, puis un `select`
 * cherche le restaurant. Depuis une salle, à 250-400 ms l'aller-retour, un
 * simple interrupteur coûtait près d'une seconde — le temps qu'il faut pour
 * appuyer une seconde fois.
 *
 * Rien n'est perdu côté sécurité : la RLS EST l'arbitre. Les policies
 * « products : owner gère » et « categories : owner gère » filtrent sur
 * `is_owner_of(restaurant_id)` — un owner ne peut toucher que ses lignes,
 * que l'application le redemande ou non. Le `.eq("restaurant_id", …)` qu'on
 * retire était une ceinture par-dessus des bretelles.
 *
 * Ce que la ligne mise à jour nous rend en prime : son `restaurant_id`, dont
 * on a besoin pour révoquer le cache du menu. Zéro ligne renvoyée = la
 * commande n'appartient pas à cet owner, et on le dit.
 */
export async function toggleProductAvailability(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const available = String(formData.get("available") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const { data: updated, error } = await supabase
    .from("products")
    .update({ is_available: available })
    .eq("id", id)
    .select("restaurant_id")
    .maybeSingle();
  if (error) throw new Error(`Modification impossible : ${error.message}`);
  if (!updated) throw new Error("Produit introuvable pour ce restaurant.");

  revalidatePath("/admin/menu");
  // L'app client sert le menu depuis le cache de données Next → toute
  // modification doit révoquer le tag pour être visible immédiatement.
  updateTag(menuTag(updated.restaurant_id as string));
}

/**
 * Fait entrer un produit dans les « Offres », ou l'en retire — d'un seul appui
 * depuis la carte du menu.
 *
 * Ce qui définit une offre est INCHANGÉ : un prix promo, ou un badge. Entrer
 * dans les offres pose donc le badge « Offre » et ne touche PAS au prix — le
 * back-office reste seul juge d'une remise, et un appui malheureux ne peut pas
 * brader un plat. Pour afficher un prix barré, ouvrez la fiche et renseignez le
 * prix promo.
 *
 * En sortir efface le badge ET le prix promo (sinon le produit resterait une
 * offre) : le plat revient à son prix normal. Il perd aussi, le cas échéant,
 * son statut « À la une », qui n'a de sens que pour une offre.
 */
export async function toggleProductOffer(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const offer = String(formData.get("offer") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();

  const patch: Record<string, unknown> = offer
    ? { badge: "Offre" }
    : { badge: null, promo_price: null };

  const { data: updated, error } = await supabase
    .from("products")
    .update(patch)
    .eq("id", id)
    .select("restaurant_id")
    .maybeSingle();
  if (error) throw new Error(`Modification impossible : ${error.message}`);
  if (!updated) throw new Error("Produit introuvable pour ce restaurant.");
  const restaurantId = updated.restaurant_id as string;

  // Sortie des offres : le rang est libéré, sinon le produit reviendrait à sa
  // place d'avant s'il était remis en offre plus tard. Best-effort (colonne
  // ajoutée par supabase/offres-ordre.sql). Une NOUVELLE offre reste sans rang
  // et se range donc en fin de liste — à l'owner de la remonter s'il le veut.
  {
    const { error: rankError } = await supabase
      .from("products")
      .update({ offer_rank: null })
      .eq("id", id);
    if (rankError && !isUndefinedColumn(rankError))
      throw new Error(`Modification impossible : ${rankError.message}`);
  }

  // « À la une » ne survit pas à la sortie des offres. Best-effort : la colonne
  // n'existe que si supabase/offre-a-la-une.sql a été joué.
  if (!offer) {
    const { error: featError } = await supabase
      .from("products")
      .update({ featured: false })
      .eq("id", id);
    if (featError && !isUndefinedColumn(featError))
      throw new Error(`Modification impossible : ${featError.message}`);
  }

  revalidatePath("/admin/menu");
  updateTag(menuTag(restaurantId));
}

/**
 * Enregistre l'ORDRE COMPLET des offres, tel que l'owner vient de le poser en
 * faisant glisser les cartes.
 *
 * Le RANG 0 est la promo que le convive voit sur l'accueil de l'app client.
 * `featured` suit toujours ce rang : les deux notions restent une seule et même
 * chose, il n'y a pas deux réglages qui peuvent se contredire.
 *
 * Comme pour les catégories, on n'écrit QUE les lignes dont le rang change, et
 * l'ensemble ordonné est exactement celui affiché (badge ou prix promo, produit
 * inactif compris) : sans cela un produit retiré du menu créerait un trou.
 */
export async function reorderOffers(formData: FormData): Promise<void> {
  const voulu = String(formData.get("ids") ?? "")
    .split(",")
    .map((v) => v.trim())
    .filter(Boolean);
  if (voulu.length < 2) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: rows, error } = await supabase
    .from("products")
    .select("id, offer_rank")
    .eq("restaurant_id", owner.restaurantId)
    .or("badge.not.is.null,promo_price.not.is.null")
    .order("offer_rank", { ascending: true, nullsFirst: false })
    .order("sort_order")
    .order("name");
  if (isUndefinedColumn(error))
    throw new Error(
      "Ordre des offres indisponible : exécutez le patch SQL supabase/offres-ordre.sql dans Supabase, puis réessayez.",
    );
  if (error) throw new Error(`Déplacement impossible : ${error.message}`);

  const actuel = (rows ?? []) as { id: string; offer_rank: number | null }[];
  const connus = new Set(actuel.map((p) => p.id));

  // L'ordre voulu d'abord, puis ce que l'appelant ne connaissait pas — à la
  // fin, dans leur ordre actuel. Une liste envoyée depuis un onglet resté
  // ouvert pendant qu'une offre était créée ailleurs ne peut pas l'effacer.
  const ordonne = [
    ...voulu.filter((id) => connus.has(id)),
    ...actuel.map((p) => p.id).filter((id) => !voulu.includes(id)),
  ];

  const rangActuel = new Map(actuel.map((p) => [p.id, p.offer_rank]));
  const aEcrire = ordonne
    .map((id, rang) => ({ id, rang }))
    .filter(({ id, rang }) => rangActuel.get(id) !== rang);

  if (aEcrire.length) {
    await Promise.all(
      aEcrire.map(({ id, rang }) =>
        supabase
          .from("products")
          .update({ offer_rank: rang })
          .eq("id", id)
          .eq("restaurant_id", owner.restaurantId),
      ),
    );
  }

  // « À la une » = le rang 0, toujours. Best-effort : la colonne `featured`
  // n'existe que si supabase/offre-a-la-une.sql a été joué.
  const { error: clearError } = await supabase
    .from("products")
    .update({ featured: false })
    .eq("restaurant_id", owner.restaurantId)
    .eq("featured", true);
  if (!clearError || isUndefinedColumn(clearError))
    await supabase
      .from("products")
      .update({ featured: true })
      .eq("id", ordonne[0])
      .eq("restaurant_id", owner.restaurantId);

  revalidatePath("/admin/menu");
  updateTag(menuTag(owner.restaurantId));
}

/**
 * Supprime le produit. L'historique des commandes n'en dépend pas
 * (snapshots dans order_items + FK « set null », cf.
 * supabase/cascade-deletes.sql). Tant que ce patch n'est pas exécuté, la
 * suppression d'un produit déjà commandé échoue en silence : repli = retrait
 * du menu (is_available=false).
 */
export async function deleteProduct(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const { error } = await supabase
    .from("products")
    .delete()
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) {
    await supabase
      .from("products")
      .update({ is_available: false })
      .eq("id", id)
      .eq("restaurant_id", owner.restaurantId);
  }

  revalidatePath("/admin/menu");
  // L'app client sert les catégories depuis le cache de données Next → toute
  // modification du menu doit révoquer le tag pour être visible immédiatement.
  updateTag(menuTag(owner.restaurantId));
  redirect("/admin/menu");
}

// ---------------------------------------------------------------------------
// Photos du profil restaurant (galerie dédiée, indépendante des produits)
// ---------------------------------------------------------------------------

/**
 * Publie la galerie du PROFIL restaurant (salle, ambiance, plats signature…),
 * affichée dans l'App Client au tap sur le logo. Indépendante du verrou
 * d'identité : le restaurant peut rafraîchir ses photos à tout moment.
 * `keepUrl` = photos conservées (ordre inclus) ; `photoFiles` = ajouts.
 */
export async function saveRestaurantGallery(
  _prev: ActionState,
  formData: FormData,
): Promise<ActionState> {
  const keep = urlsFrom(formData.getAll("keepUrl"));
  const files = filesFrom(formData.getAll("photoFiles"));
  if (keep.length + files.length > 12) return { error: "12 photos maximum." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const uploaded: string[] = [];
  for (const f of files) {
    if (f.size > 4 * 1024 * 1024) return { error: "Une photo dépasse la limite de 4 Mo." };
    const ext = (f.name.split(".").pop() || "jpg").toLowerCase();
    const path = `${owner.restaurantId}/galerie-${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 8)}.${ext}`;
    const { error: upError } = await supabase.storage
      .from("restaurant-media")
      .upload(path, f, { contentType: f.type || "image/jpeg" });
    if (upError) return { error: `Upload d'une photo impossible : ${upError.message}` };
    uploaded.push(supabase.storage.from("restaurant-media").getPublicUrl(path).data.publicUrl);
  }

  const { data: updated, error } = await supabase
    .from("restaurants")
    .update({ gallery: [...keep, ...uploaded] })
    .eq("id", owner.restaurantId)
    .select("slug")
    .maybeSingle();
  if (error) {
    return {
      error: isUndefinedColumn(error)
        ? "Galerie non activée en base — exécutez supabase/restaurant-gallery.sql dans Supabase, puis réessayez."
        : `Enregistrement impossible : ${error.message}`,
    };
  }

  revalidatePath("/admin/theme");
  // Le profil public lit la galerie via le résumé en cache → révocation.
  if (updated?.slug) updateTag(restaurantTag(updated.slug));
  return { success: "Photos du restaurant publiées — visibles sur le profil client." };
}

// ---------------------------------------------------------------------------
// Équipe — recherche par code SRV-XXXX, invitation, tables, retrait
// ---------------------------------------------------------------------------

export interface ServerPreview {
  id: string;
  code: string;
  name: string;
  avatar: string;
  years: number;
  rating: number | null;
  verified: boolean;
  alreadyLinked: boolean;
}

export type LookupState = ActionState & { found?: ServerPreview };

/** Recherche d'un serveur par son ID unique (communiqué à l'owner). */
export async function lookupServer(_prev: LookupState, formData: FormData): Promise<LookupState> {
  const code = String(formData.get("code") ?? "").trim().toUpperCase();
  if (!code) return { error: "Saisissez un code serveur (ex. SRV-1003)." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: server } = await supabase
    .from("servers")
    .select(
      "id, unique_server_id, years_experience, verification_status, profiles ( full_name, avatar_url )",
    )
    .eq("unique_server_id", code)
    .maybeSingle();

  if (!server) return { error: `Aucun serveur avec le code ${code}.` };

  type ServerRow = {
    id: string;
    unique_server_id: string;
    years_experience: number;
    verification_status: string;
    profiles: { full_name: string | null; avatar_url: string | null } | null;
  };
  const s = server as unknown as ServerRow;

  const [{ data: link }, { data: ratings }] = await Promise.all([
    supabase
      .from("server_restaurant_links")
      .select("id, status")
      .eq("server_id", s.id)
      .eq("restaurant_id", owner.restaurantId)
      .maybeSingle(),
    supabase.from("ratings").select("rating").eq("server_id", s.id).eq("target", "server"),
  ]);

  const ratingValues = (ratings ?? []).map((r) => Number(r.rating));
  return {
    found: {
      id: s.id,
      code: s.unique_server_id,
      name: s.profiles?.full_name ?? "Serveur",
      avatar: s.profiles?.avatar_url ?? "",
      years: s.years_experience,
      rating: ratingValues.length
        ? ratingValues.reduce((a, b) => a + b, 0) / ratingValues.length
        : null,
      verified: s.verification_status === "verified",
      alreadyLinked: !!link && ["pending", "active"].includes(link.status ?? ""),
    },
  };
}

/** Envoie l'invitation d'équipe (lien pending + notification au serveur). */
export async function inviteServer(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const serverId = String(formData.get("serverId") ?? "");
  if (!serverId) return { error: "Serveur manquant." };

  const supabase = await createClient();
  // Seule action qui a besoin du NOM du restaurant (titre de la notification
  // envoyée au serveur) : elle garde la lecture complète.
  const owner = await getOwner();

  const { error } = await supabase.from("server_restaurant_links").insert({
    server_id: serverId,
    restaurant_id: owner.restaurantId,
    invited_by: owner.id,
    status: "pending",
  });
  if (error) {
    if (error.code === "23505") {
      // Lien déjà existant (refusé/retiré) → on ré-invite.
      const { error: upError } = await supabase
        .from("server_restaurant_links")
        .update({ status: "pending", invited_by: owner.id, responded_at: null })
        .eq("server_id", serverId)
        .eq("restaurant_id", owner.restaurantId);
      if (upError) return { error: upError.message };
    } else {
      return { error: error.message };
    }
  }

  // Notification best effort — l'App Serveur écoute aussi le lien en Realtime.
  await supabase.from("notifications").insert({
    profile_id: serverId,
    kind: "invitation",
    title: `Invitation de ${owner.restaurantName}`,
    body: "Vous avez reçu une invitation à rejoindre l'équipe.",
    meta: { restaurant_id: owner.restaurantId },
  });

  revalidatePath("/admin/serveurs");
  redirect("/admin/serveurs");
}

/** Retire un serveur de l'équipe (ou annule une invitation en attente). */
export async function removeServerLink(formData: FormData): Promise<void> {
  const linkId = String(formData.get("linkId") ?? "");
  if (!linkId) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: link } = await supabase
    .from("server_restaurant_links")
    .select("status")
    .eq("id", linkId)
    .eq("restaurant_id", owner.restaurantId)
    .maybeSingle();
  if (!link) return;

  if (link.status === "pending") {
    // Invitation jamais acceptée → suppression pure.
    await supabase.from("server_restaurant_links").delete().eq("id", linkId);
  } else {
    // Fin de collaboration → conservée pour le CV du serveur.
    await supabase
      .from("server_restaurant_links")
      .update({ status: "removed", assigned_tables: [], ended_at: new Date().toISOString().slice(0, 10) })
      .eq("id", linkId);
  }

  revalidatePath("/admin/serveurs");
}

/** Assigne les tables cochées au serveur (remplace l'assignation existante). */
export async function assignTables(formData: FormData): Promise<void> {
  const linkId = String(formData.get("linkId") ?? "");
  if (!linkId) return;
  const tableIds = formData.getAll("tables").map(String);

  const supabase = await createClient();
  const owner = await getOwnerScope();
  const { error } = await supabase
    .from("server_restaurant_links")
    .update({ assigned_tables: tableIds })
    .eq("id", linkId)
    .eq("restaurant_id", owner.restaurantId);
  if (error) throw new Error(`Assignation impossible : ${error.message}`);

  revalidatePath("/admin/serveurs");
  redirect("/admin/serveurs");
}

// ---------------------------------------------------------------------------
// Thème — personnalisation de l'app client
// ---------------------------------------------------------------------------

/**
 * Liens publics (Google Maps, Instagram, Facebook) — proposés au client après
 * paiement, sur l'écran de notation.
 *
 * L'owner peut les poser LUI-MÊME, mais UNE SEULE FOIS : un lien déjà
 * renseigné n'est plus modifiable ici. C'est le même principe que l'identité
 * visuelle — ces adresses partent chez les clients, elles ne se changent pas
 * en plein service. Ensuite, seule l'équipe Guesto peut les corriger.
 *
 * Volontairement SÉPARÉ de `saveTheme` : un restaurant déjà lancé a
 * `theme_locked = true` et ne pourrait donc plus jamais poser ses liens.
 */
export async function savePublicLinks(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: current, error: readError } = await supabase
    .from("restaurants")
    .select("slug, google_maps_url, instagram_url, facebook_url")
    .eq("id", owner.restaurantId)
    .maybeSingle();
  if (readError)
    return {
      error: "Liens publics non activés — exécutez supabase/restaurant-social-links.sql.",
    };

  const before = (current ?? {}) as Record<string, string | null>;
  const FIELDS: { form: string; col: string; label: string }[] = [
    { form: "googleMapsUrl", col: "google_maps_url", label: "Google Maps" },
    { form: "instagramUrl", col: "instagram_url", label: "Instagram" },
    { form: "facebookUrl", col: "facebook_url", label: "Facebook" },
  ];

  const patch: Record<string, string> = {};
  for (const f of FIELDS) {
    // Déjà posé : on ignore la valeur envoyée plutôt que de la refuser — le
    // champ est en lecture seule dans l'interface, seul un envoi forgé
    // arriverait ici.
    if ((before[f.col] ?? "").trim()) continue;
    const value = String(formData.get(f.form) ?? "").trim();
    if (!value) continue;
    if (!/^https?:\/\//i.test(value))
      return { error: `Le lien ${f.label} doit commencer par https://` };
    if (value.length > 500) return { error: `Le lien ${f.label} est trop long.` };
    patch[f.col] = value;
  }

  if (Object.keys(patch).length === 0)
    return { error: "Aucun nouveau lien à enregistrer." };

  const { error } = await supabase
    .from("restaurants")
    .update(patch)
    .eq("id", owner.restaurantId);
  if (error) return { error: error.message };

  revalidatePath("/admin/theme");
  // Le cache de l'App Client est indexé par SLUG, pas par id.
  updateTag(restaurantTag(String(before.slug ?? "")));
  return { success: "Liens publics enregistrés. Contactez Guesto pour les modifier." };
}

/**
 * Choix du PARCOURS DE COMMANDE du restaurant — deux étapes que tout le monde
 * ne tient pas :
 *
 *   · la confirmation du serveur en salle ;
 *   · l'étape « Prête ».
 *
 * Ce réglage ne touche PAS au cycle en base : les six statuts et leur trigger
 * restent en place, l'application enchaîne l'étape sautée
 * (cf. supabase/parcours-commande.sql). Un restaurant peut donc rebrancher une
 * étape à tout moment sans laisser de commande dans un état impossible.
 */
export async function saveOrderWorkflow(
  _prev: ActionState,
  formData: FormData,
): Promise<ActionState> {
  const skipConfirmation = formData.get("skipConfirmation") === "on";
  const skipPreparing = formData.get("skipPreparing") === "on";
  const skipReady = formData.get("skipReady") === "on";

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error } = await supabase
    .from("restaurants")
    .update({
      skip_server_confirmation: skipConfirmation,
      skip_preparing_step: skipPreparing,
      skip_ready_step: skipReady,
    })
    .eq("id", owner.restaurantId);

  if (isUndefinedColumn(error))
    return {
      error:
        "Réglage indisponible : exécutez le patch SQL supabase/parcours-commande.sql dans Supabase, puis réessayez.",
    };
  if (error) return { error: `Enregistrement impossible : ${error.message}` };

  // Toutes les vues qui proposent une étape suivante.
  revalidatePath("/admin");
  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  revalidatePath("/admin/theme");

  return {
    success:
      skipConfirmation || skipPreparing || skipReady
        ? "Parcours enregistré — les étapes retirées n'apparaissent plus en salle."
        : "Parcours complet enregistré — les six étapes sont actives.",
  };
}

export async function saveTheme(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const name = String(formData.get("name") ?? "").trim();
  const primary = String(formData.get("primary") ?? "#F4682E");
  const secondary = String(formData.get("secondary") ?? "#F8964F");
  const font = String(formData.get("font") ?? "Poppins");
  const logoFile = formData.get("logoFile");
  const coverFile = formData.get("coverFile");

  if (!name) return { error: "Le nom du restaurant est requis." };
  if (!/^#[0-9a-fA-F]{6}$/.test(primary) || !/^#[0-9a-fA-F]{6}$/.test(secondary))
    return { error: "Couleur invalide." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  // IDENTITÉ VERROUILLÉE APRÈS LA 1re PUBLICATION.
  //
  // Nom, logo et couleurs figurent sur les QR codes imprimés et dans l'App
  // Client : on ne les laisse pas changer en plein service. L'owner configure
  // une fois, puis seule l'équipe Guesto peut rouvrir (theme-lock.sql).
  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("theme_locked, slug")
    .eq("id", owner.restaurantId)
    .maybeSingle();

  if (restaurant?.theme_locked) {
    return {
      error:
        "La personnalisation est verrouillée. Contactez l'équipe Guesto pour modifier le nom, le logo ou le thème.",
    };
  }

  let logoUrl: string | undefined;
  if (logoFile instanceof File && logoFile.size > 0) {
    if (logoFile.size > 2 * 1024 * 1024) return { error: "Logo trop lourd (max 2 Mo)." };
    const ext = (logoFile.name.split(".").pop() || "png").toLowerCase();
    const path = `${owner.restaurantId}/logo-${Date.now()}.${ext}`;
    const { error: upError } = await supabase.storage
      .from("restaurant-media")
      .upload(path, logoFile, { contentType: logoFile.type || "image/png" });
    if (upError) return { error: `Upload du logo impossible : ${upError.message}` };
    logoUrl = supabase.storage.from("restaurant-media").getPublicUrl(path).data.publicUrl;
  }

  // Arrière-plan de l'écran d'accueil client (photo de salle, ambiance…).
  let coverUrl: string | undefined;
  if (coverFile instanceof File && coverFile.size > 0) {
    if (coverFile.size > 4 * 1024 * 1024) return { error: "Arrière-plan trop lourd (max 4 Mo)." };
    const ext = (coverFile.name.split(".").pop() || "jpg").toLowerCase();
    const path = `${owner.restaurantId}/cover-${Date.now()}.${ext}`;
    const { error: upError } = await supabase.storage
      .from("restaurant-media")
      .upload(path, coverFile, { contentType: coverFile.type || "image/jpeg" });
    if (upError) return { error: `Upload de l'arrière-plan impossible : ${upError.message}` };
    coverUrl = supabase.storage.from("restaurant-media").getPublicUrl(path).data.publicUrl;
  }

  const { error } = await supabase
    .from("restaurants")
    .update({
      name,
      accent_color: primary,
      theme: { primary, secondary, font },
      ...(logoUrl ? { logo_url: logoUrl } : {}),
      ...(coverUrl ? { cover_url: coverUrl } : {}),
      // Publication effectuée → l'identité se fige.
      theme_locked: true,
    })
    .eq("id", owner.restaurantId);
  if (error) return { error: error.message };

  revalidatePath("/admin/theme");
  revalidatePath("/");
  // Le résumé public (nom, logo, thème) est en cache côté app client : sans
  // cette révocation, la publication n'apparaîtrait qu'au bout de 5 min.
  if (restaurant?.slug) updateTag(restaurantTag(restaurant.slug));
  return {
    success:
      "Identité publiée — l'app client l'applique immédiatement. Elle est désormais verrouillée : contactez l'équipe Guesto pour toute modification.",
  };
}


// ---------------------------------------------------------------------------
// Identité fiscale
// ---------------------------------------------------------------------------

/**
 * Mentions légales imprimées en pied de ticket, et taux de TVA par défaut.
 *
 * Le matricule fiscal n'est pas un ornement : sans lui, le ticket n'est pas un
 * justificatif que le client peut présenter, ni que le restaurant peut
 * comptabiliser.
 */
export async function saveIdentiteFiscale(
  _prev: ActionState,
  formData: FormData,
): Promise<ActionState> {
  const matricule = String(formData.get("matriculeFiscal") ?? "").trim().slice(0, 40);
  const raison = String(formData.get("raisonSociale") ?? "").trim().slice(0, 160);
  const adresse = String(formData.get("adresseFiscale") ?? "").trim().slice(0, 240);
  const tauxRaw = String(formData.get("tvaTauxDefaut") ?? "").trim().replace(",", ".");
  const taux = tauxRaw ? Number(tauxRaw) : 19;

  if (!Number.isFinite(taux) || taux < 0 || taux > 100)
    return { error: "Taux de TVA invalide — indiquez un pourcentage, par exemple 19." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error } = await supabase
    .from("restaurants")
    .update({
      matricule_fiscal: matricule || null,
      raison_sociale: raison || null,
      adresse_fiscale: adresse || null,
      tva_taux_defaut: taux,
    })
    .eq("id", owner.restaurantId);

  if (error) {
    if (isUndefinedColumn(error))
      return { error: "La TVA n'est pas encore activée en base (patch supabase/tva.sql à exécuter)." };
    return { error: error.message };
  }

  revalidatePath("/admin/theme");
  updateTag(menuTag(owner.restaurantId));
  return { success: "Identité fiscale enregistrée." };
}

// ---------------------------------------------------------------------------
// Stations de production
// ---------------------------------------------------------------------------

/**
 * Crée un poste : un nom, une sortie (imprimante ou écran), des catégories.
 *
 * Le code d'appairage d'un écran est généré EN BASE (trigger de
 * supabase/stations.sql) : il doit être unique sur tout le parc, et un tirage
 * côté application ne peut pas le garantir sans aller-retour.
 */
export async function createStation(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const name = String(formData.get("name") ?? "").trim();
  const kind = String(formData.get("kind") ?? "printer") === "display" ? "display" : "printer";
  const categoryIds = formData.getAll("categoryIds").map(String).filter(Boolean);

  if (!name) return { error: "Donnez un nom au poste (« Bar », « Cuisine »…)." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error } = await supabase.from("stations").insert({
    restaurant_id: owner.restaurantId,
    name,
    kind,
    category_ids: categoryIds,
  });

  if (error) {
    // 42P01 : la table n'existe pas — patch stations.sql pas encore joué.
    if (error.code === "42P01")
      return { error: "Les postes ne sont pas encore activés en base (patch supabase/stations.sql à exécuter)." };
    return { error: error.message };
  }

  revalidatePath("/admin/stations");
  return { success: `Poste « ${name} » créé.` };
}

/** Renomme un poste, change ses catégories ou son état. */
export async function updateStation(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const id = String(formData.get("id") ?? "");
  const name = String(formData.get("name") ?? "").trim();
  const categoryIds = formData.getAll("categoryIds").map(String).filter(Boolean);
  const active = formData.get("active") !== null;

  if (!id) return { error: "Poste introuvable." };
  if (!name) return { error: "Le nom du poste est requis." };

  const supabase = await createClient();
  // La RLS cadre l'écriture : un owner ne peut toucher que ses postes.
  const { error } = await supabase
    .from("stations")
    .update({ name, category_ids: categoryIds, is_active: active })
    .eq("id", id);

  if (error) return { error: error.message };

  revalidatePath("/admin/stations");
  return { success: "Poste enregistré." };
}

/**
 * Supprime un poste.
 *
 * Rien à conserver : un poste ne porte aucun historique, seulement un
 * aiguillage. Les commandes déjà imprimées ne le référencent pas.
 */
export async function deleteStation(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  await supabase.from("stations").delete().eq("id", id);
  revalidatePath("/admin/stations");
}

// ---------------------------------------------------------------------------
// Fond de caisse et clôture Z
// ---------------------------------------------------------------------------

/**
 * Ouvre le service en déclarant le fond de caisse.
 *
 * Le fond, c'est la monnaie présente dans le tiroir AVANT la première vente.
 * Sans lui, l'écart de fin de service n'a aucun sens : on compterait de
 * l'argent qui n'est pas venu des ventes.
 *
 * Une seule session ouverte à la fois — garanti par un index unique en base,
 * pas seulement ici : deux caisses ouvertes en parallèle, ce sont deux Z qui
 * se disputent les mêmes commandes.
 */
export async function ouvrirCaisse(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const fondRaw = String(formData.get("fond") ?? "").trim().replace(",", ".");
  const fond = fondRaw ? Number(fondRaw) : 0;

  if (!Number.isFinite(fond) || fond < 0)
    return { error: "Fond de caisse invalide — indiquez un montant, par exemple 100." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error } = await supabase.from("caisse_sessions").insert({
    restaurant_id: owner.restaurantId,
    ouverte_par: owner.userId,
    fond_initial: fond,
  });

  if (error) {
    if (error.code === "42P01")
      return { error: "La caisse n'est pas encore activée en base (patch supabase/caisse-sessions.sql à exécuter)." };
    // 23505 : l'index unique a parlé — un service est déjà ouvert.
    if (error.code === "23505")
      return { error: "Un service est déjà ouvert. Clôturez-le avant d'en ouvrir un autre." };
    return { error: error.message };
  }

  revalidatePath("/admin/caisse");
  return { success: "Service ouvert." };
}

/**
 * Clôture le service : c'est le rapport Z.
 *
 * Numéroté, horodaté, **non rejouable** — la base refuse une seconde clôture.
 * Les totaux y sont FIGÉS : un Z qui se recalculerait changerait de valeur si
 * une commande était modifiée après coup, et un rapport de caisse qui bouge
 * n'est pas un rapport de caisse.
 */
export async function cloturerCaisse(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const sessionId = String(formData.get("sessionId") ?? "");
  const compteesRaw = String(formData.get("comptees") ?? "").trim().replace(",", ".");
  const comptees = compteesRaw ? Number(compteesRaw) : NaN;
  const note = String(formData.get("note") ?? "").trim().slice(0, 300);

  if (!sessionId) return { error: "Service introuvable." };
  if (!Number.isFinite(comptees) || comptees < 0)
    return { error: "Comptez le tiroir avant de clôturer — indiquez le montant trouvé." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("caisse_cloturer", {
    p_session: sessionId,
    p_comptees: comptees,
    p_note: note || null,
  });

  if (error) return { error: error.message };

  revalidatePath("/admin/caisse");
  revalidatePath("/admin");
  return { success: "Service clôturé." };
}

/**
 * Entrée ou sortie d'espèces hors vente : achat de pain, retrait de pourboire,
 * appoint de monnaie.
 *
 * Sans ces mouvements, l'écart constaté au comptage est incompréhensible — et
 * un écart qu'on ne comprend pas est un écart qu'on cesse de regarder.
 */
export async function mouvementCaisse(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const sessionId = String(formData.get("sessionId") ?? "");
  const sens = String(formData.get("sens") ?? "sortie") === "entree" ? "entree" : "sortie";
  const montantRaw = String(formData.get("montant") ?? "").trim().replace(",", ".");
  const montant = Number(montantRaw);
  const motif = String(formData.get("motif") ?? "").trim().slice(0, 120);

  if (!sessionId) return { error: "Aucun service ouvert." };
  if (!Number.isFinite(montant) || montant <= 0) return { error: "Montant invalide." };
  if (!motif) return { error: "Indiquez un motif — c'est lui qui rendra l'écart lisible ce soir." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error } = await supabase.from("caisse_mouvements").insert({
    session_id: sessionId,
    sens,
    montant,
    motif,
    cree_par: owner.userId,
  });

  if (error) return { error: error.message };

  revalidatePath("/admin/caisse");
  return { success: sens === "entree" ? "Entrée enregistrée." : "Sortie enregistrée." };
}

// ---------------------------------------------------------------------------
// Identification par PIN et journal des actes sensibles
// ---------------------------------------------------------------------------

export type IdentiteState = { error?: string; serverId?: string; nom?: string };

// ===========================================================================
// GESTES DE CAISSE : remises, offerts, annulations, transferts, encaissements
// ===========================================================================
// Toutes ces actions délèguent à une fonction SQL `security definer`. Ce n'est
// pas de la préférence de style : le contrôle des droits, le plafonnement des
// remises, le recalcul du montant dû et l'écriture au journal doivent se faire
// dans UNE transaction. Réparties entre l'interface et la base, elles auraient
// fini par diverger — et une remise sans trace est le premier vecteur de fraude
// en restauration.
//
// ── L'identité vient du PIN, et elle est facultative ──────────────────────
// `serverId` / `nom` arrivent de `sessionStorage` (IdentitePin). Personne ne
// s'étant identifié, le geste reste possible mais le journal l'attribue au
// compte connecté — le patron. C'est un choix : bloquer la caisse parce que
// personne n'a tapé son code arrêterait le service.

/** Un patch SQL manquant : on le NOMME, au lieu d'un code d'erreur opaque. */
function erreurRpc(error: { code?: string; message: string }, patch: string): string {
  if (error.code === "42883" || /does not exist/i.test(error.message))
    return `Fonctionnalité non activée en base — exécutez supabase/${patch}.`;
  return error.message;
}

/** Identité facultative issue du PIN, commune à tous les gestes. */
function identiteDe(formData: FormData) {
  const serverId = String(formData.get("serverId") ?? "").trim();
  const nom = String(formData.get("nom") ?? "").trim();
  return { p_server: serverId || null, p_nom: nom || null };
}

/**
 * Remise sur UNE ligne — en valeur ou en pourcentage.
 *
 * Le formulaire envoie l'un OU l'autre ; la conversion du pourcentage se fait
 * en base, jamais ici : deux écrans qui arrondissent différemment font une note
 * qui ne tombe plus juste.
 */
export async function remiseLigne(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const itemId = String(formData.get("itemId") ?? "");
  const mode = String(formData.get("mode") ?? "montant");
  const valeur = Number(String(formData.get("valeur") ?? "").replace(",", "."));

  if (!itemId) return { error: "Ligne introuvable." };
  if (!Number.isFinite(valeur) || valeur < 0) return { error: "Montant invalide." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("remise_ligne", {
    p_item: itemId,
    p_montant: mode === "montant" ? valeur : null,
    p_pourcent: mode === "pourcent" ? valeur : null,
    p_motif: String(formData.get("motif") ?? "").trim() || null,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "remises-et-annulations.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Remise appliquée." };
}

/** Plat OFFERT — distinct d'une remise à 100 % : la statistique diffère. */
export async function offrirLigne(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const itemId = String(formData.get("itemId") ?? "");
  if (!itemId) return { error: "Ligne introuvable." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("offrir_ligne", {
    p_item: itemId,
    p_offert: String(formData.get("offert") ?? "true") === "true",
    p_motif: String(formData.get("motif") ?? "").trim() || null,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "remises-et-annulations.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Enregistré." };
}

/**
 * Annuler une ligne DÉJÀ ENVOYÉE. Motif obligatoire — c'est le geste par
 * lequel un plat disparaît d'une note après avoir été préparé.
 */
export async function annulerLigne(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const itemId = String(formData.get("itemId") ?? "");
  const motif = String(formData.get("motif") ?? "").trim();
  if (!itemId) return { error: "Ligne introuvable." };
  if (!motif) return { error: "Indiquez pourquoi cette ligne est annulée." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("annuler_ligne", {
    p_item: itemId,
    p_motif: motif,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "remises-et-annulations.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Ligne annulée." };
}

/** Remise sur la NOTE entière. */
export async function remiseNote(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const orderId = String(formData.get("orderId") ?? "");
  const mode = String(formData.get("mode") ?? "montant");
  const valeur = Number(String(formData.get("valeur") ?? "").replace(",", "."));

  if (!orderId) return { error: "Commande introuvable." };
  if (!Number.isFinite(valeur) || valeur < 0) return { error: "Montant invalide." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("remise_commande", {
    p_order: orderId,
    p_montant: mode === "montant" ? valeur : null,
    p_pourcent: mode === "pourcent" ? valeur : null,
    p_motif: String(formData.get("motif") ?? "").trim() || null,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "remises-et-annulations.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Remise appliquée à la note." };
}

/** Déplacer une commande vers une autre table. */
export async function transfererCommande(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const orderId = String(formData.get("orderId") ?? "");
  const tableId = String(formData.get("tableId") ?? "");
  if (!orderId || !tableId) return { error: "Choisissez une table de destination." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("transferer_commande", {
    p_order: orderId,
    p_table: tableId,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "transfert-tables.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Commande déplacée." };
}

/**
 * Réunir plusieurs commandes en une seule.
 *
 * Les sources sont SUPPRIMÉES, pas annulées : une annulation pousserait
 * « votre commande a été annulée » à des convives dont le plat est en train de
 * cuire. C'est la base qui s'en charge — voir transfert-tables.sql.
 */
export async function regrouperCommandes(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const cible = String(formData.get("cible") ?? "");
  const sources = formData.getAll("sources").map(String).filter(Boolean);
  if (!cible) return { error: "Commande de destination introuvable." };
  if (sources.length === 0) return { error: "Choisissez au moins une commande à rattacher." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("regrouper_commandes", {
    p_cible: cible,
    p_sources: sources,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "transfert-tables.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: `${sources.length} commande(s) rattachée(s).` };
}

/**
 * ENCAISSER tout ou partie d'une note.
 *
 * Le montant restant n'est JAMAIS repris de l'interface : la fonction SQL le
 * relit dans sa transaction et refuse tout dépassement. Sans cela, deux
 * caissiers — ou un double-clic — encaisseraient deux fois la même table.
 */
export async function encaisserNote(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const orderId = String(formData.get("orderId") ?? "");
  const moyen = String(formData.get("moyen") ?? "cash");
  const brut = String(formData.get("montant") ?? "").replace(",", ".").trim();
  const participant = String(formData.get("participantId") ?? "").trim();

  if (!orderId) return { error: "Commande introuvable." };
  // Champ vide = on solde. C'est le cas courant, et le geste le plus rapide.
  const montant = brut === "" ? null : Number(brut);
  if (montant !== null && (!Number.isFinite(montant) || montant <= 0))
    return { error: "Montant invalide." };

  // POURBOIRE : ce que le client laisse EN PLUS. Il ne solde rien, donc il ne
  // passe jamais par le montant — sans quoi il déclencherait le refus de
  // dépassement, qui est justement ce qui protège du double encaissement.
  const brutPb = String(formData.get("pourboire") ?? "").replace(",", ".").trim();
  const pourboire = brutPb === "" ? 0 : Number(brutPb);
  if (!Number.isFinite(pourboire) || pourboire < 0)
    return { error: "Pourboire invalide." };

  const supabase = await createClient();
  const { data, error } = await supabase.rpc("encaisser", {
    p_order: orderId,
    p_moyen: moyen,
    p_montant: montant,
    p_participant: participant || null,
    p_note: String(formData.get("note") ?? "").trim() || null,
    p_pourboire: pourboire,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "paiements-multiples.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  revalidatePath("/admin/caisse");

  const restant = Number(data) || 0;
  return {
    success:
      restant > 0
        ? `Encaissé. Reste ${restant.toFixed(3)} DT.`
        : "Note soldée.",
  };
}

/**
 * Annuler un règlement saisi par erreur.
 *
 * Il n'est pas supprimé mais passé en « remboursé » : effacer une ligne de
 * caisse, même fausse, c'est ce qu'on ne fait jamais.
 */
export async function annulerReglement(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const paymentId = String(formData.get("paymentId") ?? "");
  const motif = String(formData.get("motif") ?? "").trim();
  if (!paymentId) return { error: "Règlement introuvable." };
  if (!motif) return { error: "Indiquez pourquoi ce règlement est annulé." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("annuler_encaissement", {
    p_payment: paymentId,
    p_motif: motif,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "paiements-multiples.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/caisse");
  return { success: "Règlement annulé." };
}

/**
 * Cherche un produit de la carte pour l'ajouter à une note ouverte.
 *
 * Renvoie le prix pour L'AFFICHAGE seulement : celui qui sera facturé est relu
 * en base par `caisse_ajouter_article`. Les deux peuvent différer d'une
 * seconde — un prix d'offre qui vient d'expirer — et c'est la base qui a
 * raison.
 */
export async function chercherProduitCaisse(
  q: string,
): Promise<{ id: string; nom: string; prix: number; categorie: string }[]> {
  const terme = q.trim();
  if (terme.length < 2) return [];

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data, error } = await supabase
    .from("products")
    .select("id, name, price, promo_price, categories ( name )")
    .eq("restaurant_id", owner.restaurantId)
    .eq("is_available", true)
    .ilike("name", `%${terme}%`)
    .order("name")
    .limit(12);

  if (error || !data) return [];

  return (data as unknown as {
    id: string;
    name: string;
    price: number | string;
    promo_price: number | string | null;
    categories: { name: string | null } | null;
  }[]).map((p) => {
    const normal = Number(p.price) || 0;
    const promo = p.promo_price === null ? null : Number(p.promo_price);
    return {
      id: p.id,
      nom: p.name,
      prix: promo !== null && promo > 0 && promo < normal ? promo : normal,
      categorie: p.categories?.name ?? "",
    };
  });
}

/**
 * Ajoute un article à une note ouverte, depuis la caisse.
 *
 * Le PRIX n'est jamais envoyé : `caisse_ajouter_article` le relit dans la
 * carte, avec la règle d'offre. C'est le plus ancien invariant du projet, et
 * le seul qui empêche un navigateur de décider ce qu'il paie.
 */
export async function ajouterArticleCaisse(
  _prev: ActionState,
  formData: FormData,
): Promise<ActionState> {
  const orderId = String(formData.get("orderId") ?? "");
  const productId = String(formData.get("productId") ?? "");
  const qty = Number(String(formData.get("qty") ?? "1"));

  if (!orderId || !productId) return { error: "Choisissez un produit." };
  if (!Number.isFinite(qty) || qty < 1) return { error: "Quantité invalide." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("caisse_ajouter_article", {
    p_order: orderId,
    p_product: productId,
    p_qty: qty,
    p_note: String(formData.get("note") ?? "").trim() || null,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "edition-lignes-caisse.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Article ajouté." };
}

/**
 * Corrige la quantité d'une ligne. Quantité ABSOLUE, jamais un incrément :
 * deux appuis rapides ne peuvent pas se dédoubler.
 *
 * Zéro est REFUSÉ en base, et l'erreur nomme le bon geste : retirer un plat
 * passe par « Annuler la ligne », avec motif.
 */
export async function changerQuantiteCaisse(
  _prev: ActionState,
  formData: FormData,
): Promise<ActionState> {
  const itemId = String(formData.get("itemId") ?? "");
  const qty = Number(String(formData.get("qty") ?? ""));

  if (!itemId) return { error: "Ligne introuvable." };
  if (!Number.isFinite(qty)) return { error: "Quantité invalide." };

  const supabase = await createClient();
  const { error } = await supabase.rpc("caisse_changer_quantite", {
    p_item: itemId,
    p_qty: qty,
    ...identiteDe(formData),
  });
  if (error) return { error: erreurRpc(error, "edition-lignes-caisse.sql") };

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  return { success: "Quantité corrigée." };
}

/**
 * Crée une plage de happy hour.
 *
 * ── Ce qui est validé ici, et ce qui l'est en base ───────────────────────
 * Ici : la forme (heures présentes, pourcentage numérique) — pour donner un
 * message utile sans aller-retour. En base : les bornes du pourcentage, via
 * une contrainte. La contrainte est ce qui fait autorité ; cette validation
 * n'est qu'une politesse.
 *
 * ⚠️ Une plage qui FRANCHIT MINUIT est permise et voulue : « 22:00 → 02:00 »
 * est un happy hour de nuit, pas une erreur de saisie.
 */
export async function creerHappyHour(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const nom = String(formData.get("nom") ?? "").trim();
  const debut = String(formData.get("debut") ?? "").trim();
  const fin = String(formData.get("fin") ?? "").trim();
  const remise = Number(String(formData.get("remise") ?? "").replace(",", "."));
  const jours = formData.getAll("jours").map((j) => Number(j)).filter(Number.isFinite);

  if (!nom) return { error: "Donnez un nom à cette plage." };
  if (!debut || !fin) return { error: "Indiquez l'heure de début et de fin." };
  if (!Number.isFinite(remise) || remise <= 0 || remise > 90)
    return { error: "La remise doit être comprise entre 1 et 90 %." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error } = await supabase.from("happy_hours").insert({
    restaurant_id: owner.restaurantId,
    nom,
    // Tableau VIDE = tous les jours, comme partout ailleurs dans ce schéma.
    jours,
    debut,
    fin,
    remise_pourcent: remise,
  });
  if (error) return { error: erreurRpc(error, "happy-hour.sql") };

  // Le menu porte les prix : sans cette révocation, la remise n'apparaîtrait
  // qu'au bout des cinq minutes de cache.
  updateTag(menuTag(owner.restaurantId));
  revalidatePath("/admin/happy-hour");
  revalidatePath("/admin/menu");
  return { success: "Plage créée." };
}

/** Active ou suspend une plage — sans la supprimer, pour la ressortir demain. */
export async function basculerHappyHour(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const actif = String(formData.get("actif") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  await supabase
    .from("happy_hours")
    .update({ actif })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);

  updateTag(menuTag(owner.restaurantId));
  revalidatePath("/admin/happy-hour");
  revalidatePath("/admin/menu");
}

export async function supprimerHappyHour(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  await supabase.from("happy_hours").delete().eq("id", id).eq("restaurant_id", owner.restaurantId);

  updateTag(menuTag(owner.restaurantId));
  revalidatePath("/admin/happy-hour");
  revalidatePath("/admin/menu");
}

/**
 * Ouvre une vente depuis la caisse, et redirige dessus.
 *
 * ── Pourquoi la vente naît « confirmée » ─────────────────────────────────
 * Le caissier a le client devant lui : il tape la commande, donc il la valide.
 * Lui demander de confirmer ensuite serait un clic de cérémonie. La fonction
 * SQL s'en charge, et le numéro de commande est attribué comme pour n'importe
 * quelle autre vente.
 *
 * ⚠️ `redirect()` est appelé APRÈS le bloc `try` : son signal interne
 * (`NEXT_REDIRECT`) serait avalé par un `catch`, et la page resterait sur
 * place sans rien dire.
 */
export async function ouvrirVenteCaisse(formData: FormData): Promise<void> {
  const tableId = String(formData.get("tableId") ?? "");
  const couverts = Number(String(formData.get("couverts") ?? "1")) || 1;
  if (!tableId) return;

  const supabase = await createClient();
  const { data, error } = await supabase.rpc("caisse_ouvrir_vente", {
    p_table: tableId,
    p_couverts: couverts,
    p_canal: String(formData.get("canal") ?? "sur_place"),
    ...identiteDe(formData),
  });

  // Patch non joué, ou droit refusé : on retourne au choix de la table plutôt
  // que d'ouvrir un écran de vente sans vente.
  if (error || !data) {
    redirect("/admin/caisse/vente?erreur=1");
  }

  revalidatePath("/admin/commandes");
  revalidatePath("/admin/tables");
  redirect(`/admin/caisse/vente?commande=${String(data)}`);
}

export type PinState = { error?: string; ok?: string };

/**
 * Attribue (ou remplace) le code de caisse d'un serveur.
 *
 * Le hachage et le contrôle d'unicité vivent en base (`definir_pin_serveur`,
 * supabase/caisse-pin.sql) : le PIN en clair ne doit jamais toucher une table,
 * et deux serveurs qui partageraient un code feraient attribuer les actes à la
 * mauvaise personne. Cette action ne fait que la validation de surface — celle
 * qui donne un message utile avant l'aller-retour.
 */
export async function definirPinServeur(
  _prev: PinState,
  formData: FormData,
): Promise<PinState> {
  const serverId = String(formData.get("serverId") ?? "").trim();
  const pin = String(formData.get("pin") ?? "").trim();

  if (!serverId) return { error: "Serveur introuvable." };
  if (!/^\d{4}$/.test(pin)) return { error: "Quatre chiffres, exactement." };
  // Un code deviné du premier coup ne trace personne. Ces trois-là sont les
  // premiers essayés par quiconque veut ouvrir un tiroir sans son code.
  if (/^(\d)\1{3}$/.test(pin) || pin === "1234" || pin === "4321")
    return { error: "Code trop évident (0000, 1111, 1234…). Choisissez-en un autre." };

  const supabase = await createClient();
  // Cadre le geste au restaurant de l'appelant ; la fonction SQL revérifie.
  await getOwnerScope();

  const { error } = await supabase.rpc("definir_pin_serveur", {
    p_server: serverId,
    p_pin: pin,
  });

  if (error) {
    if (error.code === "42883")
      return { error: "Les codes PIN ne sont pas activés (patch supabase/caisse-pin.sql)." };
    return { error: error.message };
  }

  revalidatePath("/admin/serveurs");
  return { ok: "Code enregistré. Communiquez-le au serveur — il ne sera plus lisible." };
}

/**
 * « Qui êtes-vous ? » — identification par code à quatre chiffres.
 *
 * Le PIN n'ouvre AUCUN accès : la session Supabase reste celle de l'owner, et
 * c'est toujours la RLS qui autorise. Il ne fait qu'une chose, mais elle est
 * décisive — il ATTRIBUE l'acte à une personne, au lieu de le mettre au compte
 * du patron par défaut.
 */
export async function identifierParPin(
  _prev: IdentiteState,
  formData: FormData,
): Promise<IdentiteState> {
  const pin = String(formData.get("pin") ?? "").trim();
  if (!/^\d{4}$/.test(pin)) return { error: "Quatre chiffres." };

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data, error } = await supabase.rpc("identifier_par_pin", {
    p_restaurant: owner.restaurantId,
    p_pin: pin,
  });

  if (error) {
    if (error.code === "42883")
      return { error: "Les codes PIN ne sont pas activés (patch supabase/caisse-pin.sql)." };
    return { error: error.message };
  }

  const ligne = (data as { server_id: string; nom: string }[] | null)?.[0];
  // On ne dit JAMAIS si le code était proche : un message plus précis
  // transformerait 10 000 combinaisons en jeu de devinettes.
  if (!ligne) return { error: "Code non reconnu." };

  return { serverId: ligne.server_id, nom: ligne.nom };
}

/**
 * Journalise un acte sensible : tiroir, annulation, remise, clôture.
 *
 * Best-effort et silencieux — un journal qui échoue ne doit jamais empêcher le
 * geste. Un caissier devant un tiroir fermé est un problème immédiat ; une
 * ligne de journal manquante ne l'est pas.
 */
export async function journaliserOperation(entree: {
  type: "tiroir" | "annulation" | "remise" | "cloture" | "reimpression";
  serverId?: string | null;
  nom?: string | null;
  orderId?: string | null;
  montant?: number | null;
  motif?: string | null;
}): Promise<void> {
  try {
    const supabase = await createClient();
    const owner = await getOwnerScope();
    await supabase.from("caisse_operations").insert({
      restaurant_id: owner.restaurantId,
      type: entree.type,
      server_id: entree.serverId ?? null,
      profile_id: owner.userId,
      nom_affiche: entree.nom ?? null,
      order_id: entree.orderId ?? null,
      montant: entree.montant ?? null,
      motif: entree.motif ?? null,
    });
  } catch {
    // Silencieux, par conception (voir ci-dessus).
  }
}
