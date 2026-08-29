"use server";

import { revalidatePath, updateTag } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { getOwner, getOwnerScope } from "@/data/admin";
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
  const { data: updated, error } = await supabase
    .from("orders")
    .update({ status: next })
    .eq("id", id)
    .select("id")
    .maybeSingle();
  if (error) throw new Error(`Changement de statut impossible : ${error.message}`);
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
  if (order.status !== "served")
    throw new Error("Seule une commande prête peut être encaissée.");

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
 * Réordonne une catégorie d'un cran (`direction` = "up" | "down").
 *
 * C'est l'ordre du menu vu par le client : mettre les entrées avant les
 * desserts change ce qu'il commande.
 *
 * Toute la liste est renumérotée 0..n-1 après permutation, plutôt que
 * d'échanger les deux `sort_order` concernés. Les valeurs héritées d'un import
 * ou d'un seed sont souvent espacées (1, 5, 9) voire nulles ou en double : un
 * simple échange produirait alors deux catégories au même rang, donc un ordre
 * indéterminé côté client. La renumérotation répare la liste au passage.
 */
export async function moveCategory(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const direction = String(formData.get("direction") ?? "");
  if (!id || (direction !== "up" && direction !== "down")) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { data: rows } = await supabase
    .from("categories")
    .select("id, sort_order")
    .eq("restaurant_id", owner.restaurantId)
    .order("sort_order")
    // Départage stable des ex æquo : sans ce second critère, l'ordre lu
    // pourrait changer d'un appel à l'autre et le déplacement « sauter ».
    .order("id");
  const list = ((rows ?? []) as { id: string }[]).map((c) => c.id);

  const index = list.indexOf(id);
  const target = index + (direction === "up" ? -1 : 1);
  if (index < 0 || target < 0 || target >= list.length) return; // déjà au bout

  [list[index], list[target]] = [list[target], list[index]];

  await Promise.all(
    list.map((catId, rank) =>
      supabase
        .from("categories")
        .update({ sort_order: rank })
        .eq("id", catId)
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
  // Un prix promo sans badge → badge « -X% » automatique : le produit apparaît
  // aussitôt dans « À la une » / la page Offres de l'app client.
  if (promoPrice !== null && !badge)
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
  };

  let patchMissing = false;

  if (id) {
    const run = (payload: Record<string, unknown>) =>
      supabase.from("products").update(payload).eq("id", id).eq("restaurant_id", owner.restaurantId);
    let { error } = await run(fields);
    if (isUndefinedColumn(error)) {
      // Colonne `videos` absente → on enregistre sans elle (video_url conservé).
      patchMissing = true;
      const { videos: _drop, variants: _drop2, supplements: _drop3, ...legacy } = fields;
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
      const { videos: _drop, variants: _drop2, supplements: _drop3, ...legacy } = payload as typeof fields;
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
 * Choisit LE produit promo « À la une » PAR DÉFAUT de l'app client (étoile sur
 * la page Menu, produits en offre uniquement). Exclusif : étoiler un produit
 * dé-étoile automatiquement l'ancien — l'index unique du patch
 * supabase/offre-a-la-une.sql le garantit aussi en base.
 */
export async function setFeaturedProduct(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const featured = String(formData.get("featured") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();

  const { error: clearError } = await supabase
    .from("products")
    .update({ featured: false })
    .eq("restaurant_id", owner.restaurantId)
    .eq("featured", true);
  if (isUndefinedColumn(clearError))
    throw new Error(
      "Sélection « À la une » indisponible : exécutez le patch SQL supabase/offre-a-la-une.sql dans Supabase, puis réessayez.",
    );
  if (clearError) throw new Error(`Sélection impossible : ${clearError.message}`);

  if (featured) {
    const { error } = await supabase
      .from("products")
      .update({ featured: true })
      .eq("id", id)
      .eq("restaurant_id", owner.restaurantId);
    if (error) throw new Error(`Sélection impossible : ${error.message}`);
  }

  revalidatePath("/admin/menu");
  updateTag(menuTag(owner.restaurantId));
}

export async function toggleProductAvailability(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const available = String(formData.get("available") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwnerScope();
  await supabase
    .from("products")
    .update({ is_available: available })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);

  revalidatePath("/admin/menu");
  // L'app client sert les catégories depuis le cache de données Next → toute
  // modification du menu doit révoquer le tag pour être visible immédiatement.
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

