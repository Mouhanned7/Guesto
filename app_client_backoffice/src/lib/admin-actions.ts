"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { getOwner } from "@/data/admin";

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
  const owner = await getOwner();
  const { error } = await supabase
    .from("orders")
    .update({ status: next })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) throw new Error(`Changement de statut impossible : ${error.message}`);

  revalidatePath("/admin/tables");
  revalidatePath("/admin");
}

export async function cancelOrder(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwner();
  const { error } = await supabase
    .from("orders")
    .update({ status: "cancelled" })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) throw new Error(`Annulation impossible : ${error.message}`);

  revalidatePath("/admin/tables");
  revalidatePath("/admin");
}

/**
 * Encaissement en fin de repas (espèces) : enregistre un paiement `cash`
 * pour le restant dû, puis passe la commande servie → payée.
 */
export async function settleCashOrder(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwner();

  const { data: order } = await supabase
    .from("orders")
    .select("total_amount, status, payments ( amount, state )")
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId)
    .maybeSingle();
  if (!order) throw new Error("Commande introuvable.");
  if (order.status !== "served")
    throw new Error("Seule une commande servie peut être encaissée.");

  const paid = ((order.payments ?? []) as { amount: number | string; state: string }[])
    .filter((p) => p.state === "succeeded")
    .reduce((s, p) => s + Number(p.amount), 0);
  const remaining = Math.max(0, Number(order.total_amount) - paid);

  if (remaining > 0) {
    const { error: payError } = await supabase.from("payments").insert({
      order_id: id,
      restaurant_id: owner.restaurantId,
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
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) throw new Error(`Clôture de la commande impossible : ${error.message}`);

  revalidatePath("/admin/tables");
  revalidatePath("/admin");
}

// ---------------------------------------------------------------------------
// Tables — création, QR, désactivation
// ---------------------------------------------------------------------------

export async function createTable(_prev: ActionState, formData: FormData): Promise<ActionState> {
  const label = String(formData.get("label") ?? "").trim();
  const seats = Number(formData.get("seats") ?? 2);
  if (!label) return { error: "Le nom de la table est requis (ex. T7)." };
  if (!Number.isInteger(seats) || seats < 1 || seats > 20)
    return { error: "Nombre de places invalide (1 à 20)." };

  const supabase = await createClient();
  const owner = await getOwner();
  const { error } = await supabase
    .from("tables")
    .insert({ restaurant_id: owner.restaurantId, label, seats });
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
  const seats = Number(formData.get("seats") ?? 2);

  if (!Number.isInteger(from) || !Number.isInteger(to) || from < 1 || to < from)
    return { error: "Plage invalide — le premier numéro doit être ≤ au dernier." };
  if (to - from + 1 > 50) return { error: "Maximum 50 tables par série." };
  if (!Number.isInteger(seats) || seats < 1 || seats > 20)
    return { error: "Nombre de places invalide (1 à 20)." };

  const supabase = await createClient();
  const owner = await getOwner();

  const rows = [];
  for (let n = from; n <= to; n++)
    rows.push({ restaurant_id: owner.restaurantId, label: `${prefix}${n}`, seats });

  const { error } = await supabase
    .from("tables")
    .upsert(rows, { onConflict: "restaurant_id,label", ignoreDuplicates: true });
  if (error) return { error: error.message };

  revalidatePath("/admin/tables");
  return { success: `Tables ${prefix}${from} → ${prefix}${to} créées — QR codes prêts.` };
}

/** Réserve / libère une table (état manuel, indépendant des commandes). */
export async function toggleTableReserved(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const reserved = String(formData.get("reserved") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwner();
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
  const owner = await getOwner();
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
  const owner = await getOwner();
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
  const owner = await getOwner();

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
  const owner = await getOwner();

  const image = await resolveCategoryImage(supabase, owner.restaurantId, name, formData);
  if (image.error) return { error: image.error };

  const { error } = await supabase
    .from("categories")
    .update({ name, emoji, image_url: image.imageUrl })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);
  if (error) return { error: error.message };

  revalidatePath("/admin/menu");
  return { success: "Catégorie mise à jour." };
}

export async function deleteCategory(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwner();
  // Les produits de la catégorie ne sont pas supprimés (FK on delete set null).
  await supabase.from("categories").delete().eq("id", id).eq("restaurant_id", owner.restaurantId);

  revalidatePath("/admin/menu");
  redirect("/admin/menu");
}

/**
 * Création / mise à jour d'un produit. Règle métier (CLAUDE.md) : un produit
 * ne peut exister sans photo — URL ou fichier uploadé vers Storage.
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
  const videoUrl = String(formData.get("videoUrl") ?? "").trim() || null;
  // Ingrédients : saisie « tomate, oignon, harissa » → text[].
  const ingredients = String(formData.get("ingredients") ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
  // Badge promo : présent → le produit rejoint l'offre « À la une » côté client.
  let badge = String(formData.get("badge") ?? "").trim() || null;
  let imageUrl = String(formData.get("imageUrl") ?? "").trim();
  const imageFile = formData.get("imageFile");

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
  const owner = await getOwner();

  // Upload de la photo si un fichier est fourni (bucket public product-media).
  if (imageFile instanceof File && imageFile.size > 0) {
    if (imageFile.size > 5 * 1024 * 1024) return { error: "Photo trop lourde (max 5 Mo)." };
    const ext = (imageFile.name.split(".").pop() || "jpg").toLowerCase();
    const path = `${owner.restaurantId}/${slugify(name)}-${Date.now()}.${ext}`;
    const { error: upError } = await supabase.storage
      .from("product-media")
      .upload(path, imageFile, { contentType: imageFile.type || "image/jpeg" });
    if (upError) return { error: `Upload de la photo impossible : ${upError.message}` };
    imageUrl = supabase.storage.from("product-media").getPublicUrl(path).data.publicUrl;
  }

  if (!imageUrl)
    return { error: "Une photo est obligatoire pour publier un produit (règle Guesto)." };

  const fields = {
    name,
    price,
    promo_price: promoPrice,
    category_id: categoryId,
    tagline,
    description,
    video_url: videoUrl,
    image_url: imageUrl,
    ingredients,
    badge,
  };

  if (id) {
    const { error } = await supabase
      .from("products")
      .update(fields)
      .eq("id", id)
      .eq("restaurant_id", owner.restaurantId);
    if (error) return { error: error.message };
  } else {
    let slug = slugify(name);
    let { error } = await supabase
      .from("products")
      .insert({ restaurant_id: owner.restaurantId, slug, ...fields });
    if (error?.code === "23505") {
      // Slug déjà pris → suffixe.
      slug = `${slug}-${Date.now() % 10000}`;
      ({ error } = await supabase
        .from("products")
        .insert({ restaurant_id: owner.restaurantId, slug, ...fields }));
    }
    if (error) return { error: error.message };
  }

  revalidatePath("/admin/menu");
  return { success: id ? "Produit mis à jour." : `« ${name} » ajouté au menu.` };
}

export async function toggleProductAvailability(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const available = String(formData.get("available") ?? "") === "true";
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwner();
  await supabase
    .from("products")
    .update({ is_available: available })
    .eq("id", id)
    .eq("restaurant_id", owner.restaurantId);

  revalidatePath("/admin/menu");
}

/** Supprime le produit ; s'il figure dans des commandes, on le retire du menu. */
export async function deleteProduct(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  if (!id) return;

  const supabase = await createClient();
  const owner = await getOwner();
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
  redirect("/admin/menu");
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
  const owner = await getOwner();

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
  const owner = await getOwner();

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
  const owner = await getOwner();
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

  if (!name) return { error: "Le nom du restaurant est requis." };
  if (!/^#[0-9a-fA-F]{6}$/.test(primary) || !/^#[0-9a-fA-F]{6}$/.test(secondary))
    return { error: "Couleur invalide." };

  const supabase = await createClient();
  const owner = await getOwner();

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

  const { error } = await supabase
    .from("restaurants")
    .update({
      name,
      accent_color: primary,
      theme: { primary, secondary, font },
      ...(logoUrl ? { logo_url: logoUrl } : {}),
    })
    .eq("id", owner.restaurantId);
  if (error) return { error: error.message };

  revalidatePath("/admin/theme");
  revalidatePath("/");
  return { success: "Thème publié — l'app client l'applique immédiatement." };
}

