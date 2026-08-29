"use server";

import { revalidatePath, updateTag } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { signOutEverywhereLocal } from "@/lib/sign-out";
import { createAdminClient } from "@/lib/supabase/admin";
import { getAdminSession } from "@/lib/session";
import { PLAN_PRICES } from "@/data/admin";
import { restaurantTag } from "@/data/restaurant";
import { REMOTE_TABLE_LABEL } from "@/lib/qr-config";
import type { LoginState } from "@/lib/auth-actions";

/**
 * Actions du back-office superadmin (équipe Guesto). Toutes passent par le
 * client SSR + RLS : les policies `is_admin()` (supabase/backoffice.sql)
 * n'ouvrent ces écritures qu'au rôle `admin` — pas de clé service_role côté app.
 */

/** Connexion superadmin : seuls les profils `admin` (équipe Guesto) entrent. */
export async function superLogin(_prev: LoginState, formData: FormData): Promise<LoginState> {
  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("password") ?? "");

  const supabase = await createClient();
  const { data, error } = await supabase.auth.signInWithPassword({ email, password });
  if (error || !data.user) return { error: "Email ou mot de passe incorrect." };

  const { data: profile } = await supabase
    .from("profiles")
    .select("role")
    .eq("id", data.user.id)
    .single();

  if (profile?.role !== "admin") {
    await supabase.auth.signOut();
    return { error: "Ce compte n'appartient pas à l'équipe Guesto." };
  }

  redirect("/superadmin");
}

export async function superLogout(): Promise<void> {
  await signOutEverywhereLocal();
  redirect("/superadmin/login");
}

/** Garde commune : jette si l'appelant n'est pas admin (défense en profondeur,
 *  la RLS refuse de toute façon l'écriture). */
async function requireAdmin() {
  const session = await getAdminSession();
  if (!session) throw new Error("Accès réservé à l'équipe Guesto.");
  return createClient();
}

// ---------------------------------------------------------------------------
// Vérification d'identité des serveurs
// ---------------------------------------------------------------------------

export async function reviewServerIdentity(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const decision = String(formData.get("decision") ?? "");
  if (!id || !["verified", "rejected"].includes(decision)) return;

  const supabase = await requireAdmin();
  const { error } = await supabase
    .from("servers")
    .update({ verification_status: decision })
    .eq("id", id);
  if (error) throw new Error(`Mise à jour impossible : ${error.message}`);

  // Notification au serveur (best effort).
  await supabase.from("notifications").insert({
    profile_id: id,
    kind: "system",
    title: decision === "verified" ? "Identité vérifiée ✔" : "Vérification refusée",
    body:
      decision === "verified"
        ? "Votre compte serveur est vérifié — vous pouvez rejoindre des équipes."
        : "Votre pièce d'identité n'a pas pu être validée. Soumettez-la à nouveau.",
  });

  revalidatePath("/superadmin/serveurs");
  revalidatePath("/superadmin");
}

// ---------------------------------------------------------------------------
// Restaurants partenaires
// ---------------------------------------------------------------------------

export async function toggleRestaurantActive(formData: FormData): Promise<void> {
  const id = String(formData.get("id") ?? "");
  const active = String(formData.get("active") ?? "") === "true";
  if (!id) return;

  const supabase = await requireAdmin();
  const { data: updated, error } = await supabase
    .from("restaurants")
    .update({ is_active: active })
    .eq("id", id)
    .select("slug")
    .maybeSingle();
  if (error) throw new Error(`Mise à jour impossible : ${error.message}`);

  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin");
  // Le résumé public du restaurant est en cache côté app client.
  if (updated?.slug) updateTag(restaurantTag(updated.slug));
}

/**
 * Modifie l'identité d'un restaurant : nom, couleurs, police, logo.
 *
 * L'owner la configure UNE FOIS puis l'écran se verrouille
 * (cf. supabase/theme-lock.sql). Toute modification ultérieure passe par
 * l'ÉQUIPE GUESTO — ici. On ne rend PAS la main à l'owner : c'est le
 * superadmin qui applique le changement demandé, le verrou restant en place.
 */
export async function updateRestaurantIdentity(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  const id = String(formData.get("id") ?? "");
  const name = String(formData.get("name") ?? "").trim();
  const primary = String(formData.get("primary") ?? "").trim();
  const secondary = String(formData.get("secondary") ?? "").trim();
  const font = String(formData.get("font") ?? "Poppins").trim();
  const logoUrl = String(formData.get("logoUrl") ?? "").trim();
  const coverUrl = String(formData.get("coverUrl") ?? "").trim();
  const googleMapsUrl = String(formData.get("googleMapsUrl") ?? "").trim();
  const instagramUrl = String(formData.get("instagramUrl") ?? "").trim();
  const facebookUrl = String(formData.get("facebookUrl") ?? "").trim();

  if (!id) return { error: "Restaurant introuvable." };
  if (!name) return { error: "Le nom du restaurant est requis." };
  if (!/^#[0-9a-fA-F]{6}$/.test(primary) || !/^#[0-9a-fA-F]{6}$/.test(secondary))
    return { error: "Couleur invalide (format attendu : #RRGGBB)." };
  // Ces liens partent en clair vers le téléphone du client : on refuse tout ce
  // qui n'est pas http(s) (un `javascript:` collé ici serait un vecteur XSS).
  for (const link of [googleMapsUrl, instagramUrl, facebookUrl]) {
    if (link && !/^https?:\/\//i.test(link))
      return { error: "Les liens doivent commencer par http:// ou https://" };
  }

  const supabase = await requireAdmin();
  const { data: updated, error } = await supabase
    .from("restaurants")
    .update({
      name,
      accent_color: primary,
      theme: { primary, secondary, font },
      // Logo / arrière-plan : remplacés seulement si une nouvelle URL est fournie.
      ...(logoUrl ? { logo_url: logoUrl } : {}),
      ...(coverUrl ? { cover_url: coverUrl } : {}),
      // Liens proposés au client après le paiement. Vider le champ les retire.
      google_maps_url: googleMapsUrl || null,
      instagram_url: instagramUrl || null,
      facebook_url: facebookUrl || null,
    })
    .eq("id", id)
    .select("slug")
    .maybeSingle();
  if (error) return { error: `Mise à jour impossible : ${error.message}` };

  revalidatePath("/superadmin/restaurants");
  // L'App Client sert le résumé (nom, logo, thème) depuis le cache Next :
  // sans cette révocation, le changement n'apparaîtrait qu'au bout de 5 min.
  revalidatePath("/");
  if (updated?.slug) updateTag(restaurantTag(updated.slug));
  return { ok: "Identité mise à jour — l'app client l'applique immédiatement." };
}

// ---------------------------------------------------------------------------
// Abonnements (gestion Guesto) + revenus plateforme
// ---------------------------------------------------------------------------

/** Attribue/edite le plan d'un restaurant (statut actif, période d'un mois). */
export async function setSubscription(formData: FormData): Promise<void> {
  const restaurantId = String(formData.get("restaurantId") ?? "");
  const plan = String(formData.get("plan") ?? "").toLowerCase();
  const status = String(formData.get("status") ?? "active");
  const price = PLAN_PRICES[plan];
  if (!restaurantId || !price) return;
  if (!["trialing", "active", "past_due", "canceled"].includes(status)) return;

  const supabase = await requireAdmin();
  const periodEnd = new Date();
  periodEnd.setMonth(periodEnd.getMonth() + 1);

  const { error } = await supabase.from("subscriptions").upsert(
    {
      restaurant_id: restaurantId,
      plan,
      status,
      price_tnd: price,
      current_period_start: new Date().toISOString().slice(0, 10),
      current_period_end: periodEnd.toISOString().slice(0, 10),
    },
    { onConflict: "restaurant_id" },
  );
  if (error) throw new Error(`Mise à jour de l'abonnement impossible : ${error.message}`);

  revalidatePath("/superadmin/abonnements");
  revalidatePath("/superadmin");
}

// ---------------------------------------------------------------------------
// CRUD des comptes d'accès (restaurant back-office + serveur)
// ---------------------------------------------------------------------------
//
// Ces opérations créent/modifient/suppriment des comptes Supabase Auth
// (e-mail + mot de passe) : elles exigent la clé service_role (createAdminClient).
// On vérifie TOUJOURS la session admin avant, puis on agit avec le client admin
// qui contourne la RLS. Le trigger `handle_new_user` crée le profil (rôle lu
// dans user_metadata) ; on complète ensuite la ligne métier (restaurant/serveur).

export type AccountState = { error?: string; ok?: string };

/** Garde admin dédiée aux actions service_role : jette si l'appelant n'est pas admin. */
/** Colonne absente (patch SQL non joué) — PostgREST répond 42703 / PGRST204. */
const isMissingColumn = (e: { code?: string; message?: string } | null): boolean =>
  !!e && (e.code === "42703" || e.code === "PGRST204");

async function requireAdminSession() {
  const session = await getAdminSession();
  if (!session) throw new Error("Accès réservé à l'équipe Guesto.");
}

/**
 * Erreur Auth Supabase → message français, en conservant de quoi diagnostiquer.
 *
 * `error.message` seul ne suffit pas : quand GoTrue répond avec un corps vide
 * (500, 401 du gateway…), supabase-js le sérialise en `"{}"` et l'écran
 * affichait « Opération refusée : {} », sans rien d'exploitable. On remonte
 * donc le code HTTP et le code d'erreur, et on écrit l'objet complet dans les
 * logs serveur — seul endroit où il est sûr de l'afficher.
 */
function describeAuthError(error: unknown, context: string): string {
  const e = error as { message?: string; status?: number; code?: string; name?: string };
  console.error(`[superadmin] ${context} :`, error);

  const raw = (e?.message ?? "").trim();
  const isEmpty = raw === "" || raw === "{}";

  if (!isEmpty) return humanizeAuthError(raw);

  const status = e?.status;
  if (status === 401 || status === 403) {
    return (
      "Supabase a refusé la clé secrète (HTTP " + status + "). Vérifiez que " +
      "SUPABASE_SERVICE_ROLE_KEY est bien la clé « sb_secret_… » de CE projet, " +
      "collée sans espace ni guillemets, et que le serveur a été redémarré."
    );
  }
  if (status === 404) return "Ce compte n'existe plus dans Supabase Auth.";
  if (status === 422) return "Valeur refusée : cet e-mail est peut-être déjà utilisé par un autre compte.";
  if (status === 500) {
    return (
      "Supabase a renvoyé une erreur interne (500). Cause la plus fréquente sur " +
      "un changement d'e-mail : « Secure email change » est actif dans " +
      "Authentication → Providers → Email, mais le SMTP du projet n'est pas " +
      "configuré. Désactivez-le, ou configurez un SMTP."
    );
  }
  return `Opération refusée par Supabase${status ? ` (HTTP ${status})` : ""} — détail dans les logs du serveur.`;
}

/** Traduit les erreurs Auth Supabase les plus courantes en français. */
function humanizeAuthError(message: string): string {
  const m = message.toLowerCase();
  if (m.includes("already been registered") || m.includes("already registered") || m.includes("duplicate"))
    return "Un compte existe déjà avec cet e-mail.";
  if (m.includes("password")) return "Mot de passe trop faible (6 caractères minimum).";
  if (m.includes("service_role") || m.includes("SUPABASE_SERVICE_ROLE_KEY")) return message;
  // « Invalid API key » ne dit RIEN de la cause réelle, qui est presque
  // toujours la même : Supabase a basculé le projet sur les nouvelles clés
  // (`sb_publishable_` / `sb_secret_`), ce qui DÉSACTIVE les anciennes clés JWT
  // — mais `SUPABASE_SERVICE_ROLE_KEY` contient encore l'ancienne (`eyJ…`).
  if (m.includes("invalid api key")) {
    return (
      "Clé service_role refusée par Supabase. Si votre clé publique commence " +
      "par « sb_publishable_ », les anciennes clés JWT (« eyJ… ») sont " +
      "désactivées : remplacez SUPABASE_SERVICE_ROLE_KEY par la clé secrète " +
      "« sb_secret_… » (Supabase → Project Settings → API Keys → Secret keys), " +
      "puis redémarrez le serveur."
    );
  }
  return `Opération refusée : ${message}`;
}

/**
 * Change la photo de profil d'un serveur (équipe Guesto).
 *
 * Par défaut, la photo d'un serveur est le SELFIE de sa vérification
 * d'identité (cf. supabase/server-avatar.sql). Cette action sert aux cas où ce
 * selfie ne convient pas : cadrage raté, visage peu lisible, ou demande du
 * serveur lui-même.
 *
 * Nécessite la policy « profils : admin met à jour » du même patch — sans
 * elle, la RLS limite l'écriture de `profiles` à son propre compte.
 */
export async function updateServerAvatar(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  const supabase = await requireAdmin();

  const userId = String(formData.get("userId") ?? "");
  const file = formData.get("avatar");
  if (!userId) return { error: "Compte introuvable." };
  if (!(file instanceof File) || file.size === 0) return { error: "Choisissez une photo." };
  if (file.size > 5 * 1024 * 1024) return { error: "Photo trop lourde (max 5 Mo)." };

  const ext = (file.name.split(".").pop() || "jpg").toLowerCase();
  // Horodaté : une URL stable serait servie depuis le cache du navigateur et
  // l'ancienne photo resterait affichée après le remplacement.
  const path = `${userId}/avatar-${Date.now()}.${ext}`;
  const { error: upError } = await supabase.storage
    .from("avatars")
    .upload(path, file, { contentType: file.type || "image/jpeg", upsert: true });
  if (upError) return { error: `Envoi de la photo impossible : ${upError.message}` };

  const avatarUrl = supabase.storage.from("avatars").getPublicUrl(path).data.publicUrl;
  const { error } = await supabase.from("profiles").update({ avatar_url: avatarUrl }).eq("id", userId);
  if (error) {
    return {
      error: error.message.toLowerCase().includes("policy")
        ? "Écriture refusée : exécutez supabase/server-avatar.sql (policy « profils : admin met à jour »)."
        : `Enregistrement impossible : ${error.message}`,
    };
  }

  revalidatePath("/superadmin/serveurs");
  revalidatePath("/admin/serveurs");
  return { ok: "Photo mise à jour." };
}

/** slug web à partir d'un nom (« Le Petit Tunis » → « le-petit-tunis »). */
function slugify(input: string): string {
  return input
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}

/**
 * Nom par défaut d'un restaurant créé à la volée : la partie locale de
 * l'e-mail, remise en forme (« contact@petit-tunis.tn » → « Petit Tunis »).
 * L'équipe Guesto ouvre souvent le compte avant de connaître l'enseigne
 * exacte ; l'owner la corrigera à sa première connexion.
 */
function defaultRestaurantName(email: string): string {
  const local = email.split("@")[0]?.replace(/[._-]+/g, " ").trim() ?? "";
  const pretty = local
    .split(/\s+/)
    .filter(Boolean)
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
    .join(" ");
  return pretty || "Nouveau restaurant";
}

/**
 * Slug libre dérivé de `base`. Deux restaurants peuvent porter le même nom par
 * défaut (« Contact ») : sans ce suffixe, la création du second échouerait sur
 * la contrainte d'unicité.
 */
async function freeSlug(admin: ReturnType<typeof createAdminClient>, base: string): Promise<string> {
  const root = slugify(base) || "restaurant";
  const { data } = await admin.from("restaurants").select("slug").like("slug", `${root}%`);
  const taken = new Set((data ?? []).map((r) => r.slug as string));
  if (!taken.has(root)) return root;
  for (let i = 2; i < 500; i++) if (!taken.has(`${root}-${i}`)) return `${root}-${i}`;
  return `${root}-${Date.now()}`;
}

/**
 * Crée un compte propriétaire (accès back-office) + son restaurant.
 * L'owner se connecte ensuite sur /admin/login avec l'e-mail et le mot de passe
 * définis ici.
 *
 * Seuls l'e-mail et le mot de passe sont obligatoires : le nom, le slug et la
 * ville prennent une valeur par défaut, que l'owner ajuste ensuite lui-même
 * depuis son écran d'identité (qu'il ne peut publier qu'une fois).
 */
export async function createRestaurantAccount(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  await requireAdminSession();

  const city = String(formData.get("city") ?? "").trim();
  const ownerName = String(formData.get("ownerName") ?? "").trim();
  const email = String(formData.get("email") ?? "").trim().toLowerCase();
  const password = String(formData.get("password") ?? "");

  if (!/.+@.+\..+/.test(email)) return { error: "E-mail invalide." };
  if (password.length < 6) return { error: "Mot de passe : 6 caractères minimum." };

  const name = String(formData.get("name") ?? "").trim() || defaultRestaurantName(email);

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  const slug = await freeSlug(admin, String(formData.get("slug") ?? "").trim() || name);

  // 1) Compte Auth (le trigger crée le profil avec le rôle owner).
  const { data: created, error: authError } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { role: "owner", full_name: ownerName || name },
  });
  if (authError || !created.user)
    return { error: describeAuthError(authError, "création du compte restaurant") };

  const userId = created.user.id;

  // Le profil est créé par trigger, mais on force le rôle owner (idempotent) au
  // cas où le projet n'aurait pas le trigger à jour.
  await admin.from("profiles").update({ role: "owner", full_name: ownerName || name, email }).eq("id", userId);

  // 2) Restaurant rattaché à ce propriétaire.
  const { error: restoError } = await admin.from("restaurants").insert({
    owner_id: userId,
    slug,
    name,
    city: city || null,
  });
  if (restoError) {
    // Rollback best-effort du compte Auth pour ne pas laisser d'orphelin.
    await admin.auth.admin.deleteUser(userId).catch(() => {});
    const dup = restoError.message.toLowerCase().includes("duplicate") || restoError.code === "23505";
    return { error: dup ? `Le slug « ${slug} » est déjà pris — changez le nom.` : `Restaurant non créé : ${restoError.message}` };
  }

  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin");
  return { ok: `« ${name} » créé — l'owner se connecte avec ${email}.` };
}

/** Crée un compte serveur (e-mail + mot de passe) déjà vérifié. */
export async function createServerAccount(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  await requireAdminSession();

  const fullName = String(formData.get("fullName") ?? "").trim();
  const email = String(formData.get("email") ?? "").trim().toLowerCase();
  const password = String(formData.get("password") ?? "");
  const years = Math.max(0, Math.min(60, Number(formData.get("years") ?? 0) || 0));

  if (!fullName) return { error: "Le nom du serveur est requis." };
  if (!/.+@.+\..+/.test(email)) return { error: "E-mail invalide." };
  if (password.length < 6) return { error: "Mot de passe : 6 caractères minimum." };

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  const { data: created, error: authError } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { role: "server", full_name: fullName },
  });
  if (authError || !created.user)
    return { error: describeAuthError(authError, "création du compte serveur") };

  const userId = created.user.id;
  await admin.from("profiles").update({ role: "server", full_name: fullName, email }).eq("id", userId);

  // Ligne serveur : le code SRV-XXXX est généré par trigger (unique_server_id
  // vide). id_number_hash est requis/unique — l'admin ne fournit pas de carte,
  // on met un marqueur unique. Compte créé par l'admin → déjà « vérifié ».
  const { error: serverError } = await admin.from("servers").insert({
    id: userId,
    unique_server_id: "",
    id_number_hash: `admin-${userId}`,
    verification_status: "verified",
    years_experience: years,
  });
  if (serverError) {
    await admin.auth.admin.deleteUser(userId).catch(() => {});
    return { error: `Serveur non créé : ${serverError.message}` };
  }

  revalidatePath("/superadmin/serveurs");
  revalidatePath("/superadmin");
  return { ok: `Compte serveur créé — connexion avec ${email}.` };
}

/** Change l'e-mail et/ou réinitialise le mot de passe d'un compte existant. */
export async function updateAccountCredentials(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  await requireAdminSession();

  const userId = String(formData.get("userId") ?? "");
  const email = String(formData.get("email") ?? "").trim().toLowerCase();
  const password = String(formData.get("password") ?? "");
  if (!userId) return { error: "Compte introuvable." };

  const patch: { email?: string; password?: string; email_confirm?: boolean } = {};
  if (email) {
    if (!/.+@.+\..+/.test(email)) return { error: "E-mail invalide." };
    patch.email = email;
    patch.email_confirm = true;
  }
  if (password) {
    if (password.length < 6) return { error: "Mot de passe : 6 caractères minimum." };
    patch.password = password;
  }
  if (!patch.email && !patch.password) return { error: "Renseignez un nouvel e-mail ou un nouveau mot de passe." };

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  // Les deux champs sont envoyés SÉPARÉMENT. Groupés, un refus sur l'e-mail
  // (déjà pris, SMTP absent…) annulait aussi le changement de mot de passe, et
  // le message ne disait pas lequel des deux avait échoué.
  if (patch.password) {
    const { error } = await admin.auth.admin.updateUserById(userId, { password: patch.password });
    if (error) return { error: describeAuthError(error, "changement de mot de passe") };
  }
  if (patch.email) {
    const { error } = await admin.auth.admin.updateUserById(userId, {
      email: patch.email,
      email_confirm: true,
    });
    if (error) {
      const detail = describeAuthError(error, "changement d'e-mail");
      return {
        error: patch.password
          ? `Mot de passe changé, mais e-mail refusé. ${detail}`
          : detail,
      };
    }
    // Garde profiles.email cohérent avec l'e-mail de connexion.
    await admin.from("profiles").update({ email: patch.email }).eq("id", userId);
  }

  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin/serveurs");
  return {
    ok: `Identifiants mis à jour${patch.email ? ` · e-mail : ${patch.email}` : ""}${patch.password ? " · mot de passe changé" : ""}.`,
  };
}

/**
 * Supprime définitivement un compte.
 * `kind=restaurant` : on retire d'abord les restaurants du propriétaire (cascade
 * tables/menu/commandes) car restaurants.owner_id ne se supprime pas en cascade,
 * puis le compte Auth (cascade profil). `kind=server` : la suppression du compte
 * Auth cascade profil → serveur.
 */
export async function deleteAccount(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  await requireAdminSession();

  const userId = String(formData.get("userId") ?? "");
  const kind = String(formData.get("kind") ?? "");
  if (!userId) return { error: "Compte introuvable." };

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  if (kind === "restaurant") {
    const { error: delResto } = await admin.from("restaurants").delete().eq("owner_id", userId);
    if (delResto) return { error: `Suppression du restaurant impossible : ${delResto.message}` };
  }

  const { error } = await admin.auth.admin.deleteUser(userId);
  if (error) return { error: describeAuthError(error, "suppression du compte") };

  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin/serveurs");
  revalidatePath("/superadmin");
  return { ok: "Compte supprimé." };
}

// ---------------------------------------------------------------------------
// Type d'établissement et table « En ligne »
// ---------------------------------------------------------------------------

/**
 * Bascule un restaurant entre COMMANDE À TABLE et CARTE SEULE (fast-food).
 *
 * En carte seule, l'app du convive n'affiche que le menu : ni panier, ni
 * paiement, ni chat, ni suivi. Rien n'est supprimé en base — le jour où
 * l'établissement veut prendre les commandes, on repasse le drapeau et tout
 * revient (supabase/carte-seule.sql).
 *
 * C'est un réglage de l'ÉQUIPE GUESTO, pas de l'owner : il détermine ce que
 * l'abonnement couvre.
 */
export async function setRestaurantMenuOnly(formData: FormData): Promise<void> {
  await requireAdminSession();

  const restaurantId = String(formData.get("restaurantId") ?? "");
  const menuOnly = String(formData.get("menuOnly") ?? "") === "true";
  if (!restaurantId) return;

  const supabase = await requireAdmin();
  const { error } = await supabase
    .from("restaurants")
    .update({ menu_only: menuOnly })
    .eq("id", restaurantId);
  if (isMissingColumn(error))
    throw new Error(
      "Mode indisponible : exécutez le patch SQL supabase/carte-seule.sql dans Supabase, puis réessayez.",
    );
  if (error) throw new Error(`Changement de mode impossible : ${error.message}`);

  const { data: resto } = await supabase
    .from("restaurants")
    .select("slug")
    .eq("id", restaurantId)
    .maybeSingle();
  // L'app client lit le mode depuis le cache de données Next : sans cette
  // révocation, un fast-food garderait son panier jusqu'à 5 minutes.
  if (resto?.slug) updateTag(restaurantTag(resto.slug as string));

  revalidatePath("/superadmin/restaurants");
}

/**
 * Crée si besoin la table « En ligne » d'un restaurant et renvoie son jeton QR.
 *
 * Cette table virtuelle n'est sur aucun plan de salle : son lien se partage
 * (réseaux, vitrine, flyer) et les commandes qui en viennent arrivent dessus.
 * L'owner peut la créer depuis son back-office — mais un fast-food en carte
 * seule n'a personne pour le faire, et c'est justement lui qui en a le plus
 * besoin. D'où ce bouton côté équipe Guesto.
 *
 * `upsert` avec `ignoreDuplicates` : rejouable, elle ne se crée qu'une fois.
 */
export async function ensureRemoteTable(formData: FormData): Promise<void> {
  await requireAdminSession();

  const restaurantId = String(formData.get("restaurantId") ?? "");
  if (!restaurantId) return;

  const supabase = await requireAdmin();
  const { error } = await supabase
    .from("tables")
    .upsert(
      { restaurant_id: restaurantId, label: REMOTE_TABLE_LABEL },
      { onConflict: "restaurant_id,label", ignoreDuplicates: true },
    );
  if (error) throw new Error(`Création de la table en ligne impossible : ${error.message}`);

  revalidatePath("/superadmin/restaurants");
}

// ---------------------------------------------------------------------------
// Muter un serveur d'un restaurant à un autre
// ---------------------------------------------------------------------------

/**
 * Change l'établissement où un serveur travaille — ou l'en retire.
 *
 * Normalement, un serveur rejoint une maison sur INVITATION de l'owner, et la
 * quitte de la même façon. L'équipe Guesto a besoin du geste direct : un
 * restaurant qui ferme, un owner injoignable, un serveur bloqué dans une
 * équipe qui n'existe plus.
 *
 * DEUX ÉCRITURES, dans cet ordre :
 *   1. les liens actifs actuels passent en `removed`, datés du jour ;
 *   2. le nouveau lien est posé (ou rouvert) en `active`.
 *
 * `assigned_tables` EST REMIS À VIDE. Ce champ contient des identifiants de
 * `tables` — ceux de l'ANCIEN restaurant. Les transporter donnerait un serveur
 * assigné à des tables qui n'existent pas chez son nouvel employeur, et les
 * requêtes qui exigent une appartenance échoueraient en silence. Vide signifie
 * « toute la salle » (cf. CLAUDE.md) : le bon défaut, à l'owner d'affiner.
 *
 * Les deux owners sont PRÉVENUS. Le trigger de `serveur-mono-restaurant.sql`
 * ne s'en chargerait pas ici : il notifie quand un lien devient actif ALORS
 * QUE d'autres le sont encore, or on ferme les anciens d'abord. Personne ne
 * doit découvrir en plein service qu'un serveur a changé de maison.
 */
export async function transferServer(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  await requireAdminSession();

  const serverId = String(formData.get("serverId") ?? "");
  const restaurantId = String(formData.get("restaurantId") ?? "");
  if (!serverId) return { error: "Serveur introuvable." };

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  const aujourdhui = new Date().toISOString().slice(0, 10);

  // Le nom du serveur et les liens qu'on va fermer — lus AVANT, pour pouvoir
  // écrire des notifications qui disent qui part et d'où.
  const [{ data: profil }, { data: actifs }] = await Promise.all([
    admin.from("profiles").select("full_name").eq("id", serverId).maybeSingle(),
    admin
      .from("server_restaurant_links")
      .select("restaurant_id, restaurants ( name, owner_id )")
      .eq("server_id", serverId)
      .eq("status", "active"),
  ]);
  const nomServeur = (profil?.full_name as string) || "Ce serveur";

  type Actif = { restaurant_id: string; restaurants: { name: string; owner_id: string } | null };
  const liens = (actifs ?? []) as unknown as Actif[];

  if (restaurantId && liens.some((l) => l.restaurant_id === restaurantId))
    return { error: `${nomServeur} travaille déjà dans cet établissement.` };

  // 1. Fermer les affectations en cours.
  if (liens.length) {
    const { error } = await admin
      .from("server_restaurant_links")
      .update({ status: "removed", ended_at: aujourdhui, assigned_tables: [] })
      .eq("server_id", serverId)
      .eq("status", "active");
    if (error) return { error: `Retrait de l'ancienne équipe impossible : ${error.message}` };
  }

  // 2. Poser la nouvelle. `upsert` sur (server_id, restaurant_id) : un serveur
  //    qui revient dans une maison qu'il avait quittée retrouve SA ligne, avec
  //    son historique, au lieu d'en créer une seconde (la contrainte unique la
  //    refuserait de toute façon).
  let nomResto = "";
  if (restaurantId) {
    const { data: resto } = await admin
      .from("restaurants")
      .select("name, owner_id")
      .eq("id", restaurantId)
      .maybeSingle();
    if (!resto) return { error: "Restaurant introuvable." };
    nomResto = resto.name as string;

    const { error } = await admin.from("server_restaurant_links").upsert(
      {
        server_id: serverId,
        restaurant_id: restaurantId,
        status: "active",
        started_at: aujourdhui,
        ended_at: null,
        assigned_tables: [],
      },
      { onConflict: "server_id,restaurant_id" },
    );
    if (error) return { error: `Affectation impossible : ${error.message}` };

    if (resto.owner_id)
      await admin.from("notifications").insert({
        profile_id: resto.owner_id,
        kind: "system",
        title: "Nouveau serveur dans votre équipe",
        body: `${nomServeur} a été affecté à votre établissement par l'équipe Guesto. Il couvre toute la salle tant que vous ne lui assignez pas de tables.`,
        meta: { server_id: serverId, restaurant_id: restaurantId },
      });
  }

  // Prévenir les maisons quittées.
  for (const l of liens) {
    if (!l.restaurants?.owner_id) continue;
    await admin.from("notifications").insert({
      profile_id: l.restaurants.owner_id,
      kind: "system",
      title: "Un serveur a quitté votre équipe",
      body: nomResto
        ? `${nomServeur} a été muté vers « ${nomResto} » par l'équipe Guesto.`
        : `${nomServeur} a été retiré de votre équipe par l'équipe Guesto.`,
      meta: { server_id: serverId, restaurant_id: l.restaurant_id },
    });
  }

  revalidatePath("/superadmin/serveurs");
  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin");
  return {
    ok: nomResto
      ? `${nomServeur} travaille désormais chez « ${nomResto} ».`
      : `${nomServeur} n'est plus affecté à aucun établissement.`,
  };
}

// ---------------------------------------------------------------------------
// Purge du journal d'un restaurant
// ---------------------------------------------------------------------------

export type PurgeCounts = {
  orders: number;
  payments: number;
  ratings: number;
  productReviews: number;
  points: number;
  revenues: number;
};

export type PurgeState = { error?: string; ok?: string; counts?: PurgeCounts };

/**
 * Ce que la purge effacerait — compté AVANT d'agir.
 *
 * L'équipe voit les chiffres avant de taper le nom du restaurant : « 412
 * commandes » et « 3 commandes » n'appellent pas la même seconde de réflexion.
 */
export async function getPurgeCounts(restaurantId: string): Promise<PurgeState> {
  if (!restaurantId) return { error: "Restaurant introuvable." };
  const supabase = await requireAdmin();

  // Cinq comptages explicites : `head: true` ne ramène que le total, aucune
  // ligne ne traverse le réseau.
  const parRestaurant = (table: string) =>
    supabase
      .from(table)
      .select("id", { count: "exact", head: true })
      .eq("restaurant_id", restaurantId);

  const { data: produits } = await supabase
    .from("products")
    .select("id")
    .eq("restaurant_id", restaurantId);
  const produitIds = (produits ?? []).map((p) => p.id as string);

  const [orders, payments, ratings, points, revenues, reviews] = await Promise.all([
    parRestaurant("orders"),
    parRestaurant("payments"),
    parRestaurant("ratings"),
    parRestaurant("points_transactions"),
    parRestaurant("platform_revenues"),
    produitIds.length
      ? supabase
          .from("product_reviews")
          .select("id", { count: "exact", head: true })
          .in("product_id", produitIds)
      : Promise.resolve({ count: 0 }),
  ]);

  return {
    counts: {
      orders: orders.count ?? 0,
      payments: payments.count ?? 0,
      ratings: ratings.count ?? 0,
      productReviews: reviews.count ?? 0,
      points: points.count ?? 0,
      revenues: revenues.count ?? 0,
    },
  };
}

/**
 * EFFACE DÉFINITIVEMENT tout l'historique d'exploitation d'un restaurant :
 * commandes (et leurs articles, convives, paiements), avis restaurant et
 * serveur, avis produits, points de fidélité et revenus de plateforme liés.
 *
 * Le menu, les tables, les serveurs et le compte du restaurant NE SONT PAS
 * touchés : c'est l'usage attendu — repartir d'un service propre après des
 * essais, pas fermer l'établissement (c'est `deleteAccount` qui fait cela).
 *
 * ⚠️ LES REVENUS DE PLATEFORME PARTENT AUSSI. Ils sont calculés depuis ces
 * commandes : les garder afficherait une commission sur des commandes qui
 * n'existent plus, et fausserait les totaux du superadmin. Si la comptabilité
 * de ces revenus compte, exportez-la avant.
 *
 * DEUX GARDE-FOUS, parce qu'un clic de trop ici ne se rattrape pas :
 *   1. le nom du restaurant doit être retapé à l'identique ;
 *   2. l'identifiant doit correspondre à ce nom en base — un id périmé dans un
 *      onglet resté ouvert ne peut pas viser un autre établissement.
 *
 * Suppressions SÉQUENTIELLES et dans l'ordre des clés étrangères (paiements,
 * points, revenus, avis → puis commandes). Pas de transaction : si l'une
 * échoue, l'opération s'arrête et se REJOUE telle quelle — une purge est
 * idempotente par nature, elle efface ce qui reste.
 */
export async function purgeRestaurantLogs(
  _prev: PurgeState,
  formData: FormData,
): Promise<PurgeState> {
  await requireAdminSession();

  const restaurantId = String(formData.get("restaurantId") ?? "");
  const saisie = String(formData.get("confirmName") ?? "").trim();
  if (!restaurantId) return { error: "Restaurant introuvable." };

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  const { data: resto } = await admin
    .from("restaurants")
    .select("name, slug")
    .eq("id", restaurantId)
    .maybeSingle();
  if (!resto) return { error: "Restaurant introuvable." };

  const normalise = (v: string) =>
    v.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
  if (normalise(saisie) !== normalise(resto.name as string))
    return { error: `Le nom saisi ne correspond pas à « ${resto.name} ». Rien n'a été effacé.` };

  const { data: produits } = await admin
    .from("products")
    .select("id")
    .eq("restaurant_id", restaurantId);
  const produitIds = (produits ?? []).map((p) => p.id as string);

  // ORDRE IMPOSÉ par les clés étrangères : sur le schéma de base, `payments`,
  // `points_transactions`, `platform_revenues` et `ratings` référencent
  // `orders` SANS `on delete cascade`. Supprimer les commandes d'abord
  // échouerait sur une violation de contrainte.
  const etapes: [string, () => Promise<{ error: { message: string } | null }>][] = [
    [
      "avis produits",
      async () =>
        produitIds.length
          ? await admin.from("product_reviews").delete().in("product_id", produitIds)
          : { error: null },
    ],
    ["avis", async () => await admin.from("ratings").delete().eq("restaurant_id", restaurantId)],
    ["paiements", async () => await admin.from("payments").delete().eq("restaurant_id", restaurantId)],
    [
      "points de fidélité",
      async () => await admin.from("points_transactions").delete().eq("restaurant_id", restaurantId),
    ],
    [
      "revenus de plateforme",
      async () => await admin.from("platform_revenues").delete().eq("restaurant_id", restaurantId),
    ],
    // Les articles et les convives suivent en cascade (schema.sql).
    ["commandes", async () => await admin.from("orders").delete().eq("restaurant_id", restaurantId)],
  ];

  for (const [quoi, executer] of etapes) {
    const { error } = await executer();
    if (error)
      return {
        error:
          `Purge interrompue sur « ${quoi} » : ${error.message}. ` +
          "Les étapes précédentes sont faites — relancez pour terminer.",
      };
  }

  revalidatePath("/superadmin");
  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin/journal");
  revalidatePath("/superadmin/revenus");
  return { ok: `Journal de « ${resto.name} » effacé.` };
}

// ---------------------------------------------------------------------------
// Journal d'activité d'un restaurant
// ---------------------------------------------------------------------------

export type RestaurantLogEntry = {
  /** ISO — trié du plus récent au plus ancien. */
  at: string;
  type: "order" | "payment" | "rating";
  label: string;
};

const LOG_STATUS_FR: Record<string, string> = {
  selection: "panier en cours",
  pending_confirmation: "envoyée",
  confirmed: "confirmée",
  preparing: "en préparation",
  served: "prête",
  paid: "payée",
  cancelled: "annulée",
};

/**
 * Journal d'activité d'UN restaurant, agrégé à la demande depuis les tables
 * existantes (commandes, paiements, avis) — aucune table d'audit à maintenir.
 * Chargé au clic sur « Journal » dans la fiche restaurant du superadmin.
 */
export async function getRestaurantLog(
  restaurantId: string,
): Promise<{ error?: string; entries?: RestaurantLogEntry[] }> {
  if (!restaurantId) return { error: "Restaurant introuvable." };
  const supabase = await requireAdmin();

  const [ordersRes, paymentsRes, ratingsRes] = await Promise.all([
    supabase
      .from("orders")
      .select("order_number, status, total_amount, created_at, tables(label)")
      .eq("restaurant_id", restaurantId)
      .order("created_at", { ascending: false })
      .limit(30),
    supabase
      .from("payments")
      .select("amount, provider, state, created_at, orders!inner(restaurant_id, order_number)")
      .eq("orders.restaurant_id", restaurantId)
      .order("created_at", { ascending: false })
      .limit(20),
    supabase
      .from("ratings")
      .select("rating, target, created_at")
      .eq("restaurant_id", restaurantId)
      .order("created_at", { ascending: false })
      .limit(15),
  ]);
  if (ordersRes.error)
    return { error: `Chargement du journal impossible : ${ordersRes.error.message}` };

  const dt = (v: number) => `${Number(v).toLocaleString("fr-FR", { minimumFractionDigits: 3 })} DT`;
  const entries: RestaurantLogEntry[] = [];

  type OrderRow = {
    order_number: number | null;
    status: string;
    total_amount: number | string;
    created_at: string;
    tables: { label: string } | null;
  };
  for (const o of (ordersRes.data ?? []) as unknown as OrderRow[]) {
    entries.push({
      at: o.created_at,
      type: "order",
      label:
        `Commande #${o.order_number ?? "—"} · Table ${o.tables?.label ?? "?"} · ` +
        `${dt(Number(o.total_amount))} — ${LOG_STATUS_FR[o.status] ?? o.status}`,
    });
  }

  type PaymentRow = {
    amount: number | string;
    provider: string;
    state: string;
    created_at: string;
    orders: { order_number: number | null } | null;
  };
  for (const p of (paymentsRes.data ?? []) as unknown as PaymentRow[]) {
    const state = p.state === "succeeded" ? "réussi" : p.state === "pending" ? "en attente" : p.state;
    entries.push({
      at: p.created_at,
      type: "payment",
      label: `Paiement ${p.provider} · ${dt(Number(p.amount))} — ${state} (commande #${p.orders?.order_number ?? "—"})`,
    });
  }

  type RatingRow = { rating: number | string; target: string; created_at: string };
  for (const r of (ratingsRes.data ?? []) as unknown as RatingRow[]) {
    entries.push({
      at: r.created_at,
      type: "rating",
      label: `Avis client · ${Number(r.rating)}★ (${r.target === "server" ? "service" : "restaurant"})`,
    });
  }

  entries.sort((a, b) => (a.at < b.at ? 1 : -1));
  return { entries: entries.slice(0, 50) };
}

/** Enregistre l'encaissement du mois : revenu plateforme `subscription`. */
export async function recordSubscriptionPayment(formData: FormData): Promise<void> {
  const restaurantId = String(formData.get("restaurantId") ?? "");
  const amount = Number(String(formData.get("amount") ?? "").replace(",", "."));
  if (!restaurantId || !Number.isFinite(amount) || amount <= 0) return;

  const supabase = await requireAdmin();
  const { error } = await supabase.from("platform_revenues").insert({
    restaurant_id: restaurantId,
    kind: "subscription",
    amount,
  });
  if (error) throw new Error(`Enregistrement impossible : ${error.message}`);

  revalidatePath("/superadmin/abonnements");
  revalidatePath("/superadmin/revenus");
  revalidatePath("/superadmin");
}
