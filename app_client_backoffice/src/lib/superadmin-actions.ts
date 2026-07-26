"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { createAdminClient } from "@/lib/supabase/admin";
import { getAdminSession } from "@/lib/session";
import { PLAN_PRICES } from "@/data/admin";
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
  const supabase = await createClient();
  await supabase.auth.signOut();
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
  const { error } = await supabase
    .from("restaurants")
    .update({ is_active: active })
    .eq("id", id);
  if (error) throw new Error(`Mise à jour impossible : ${error.message}`);

  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin");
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
async function requireAdminSession() {
  const session = await getAdminSession();
  if (!session) throw new Error("Accès réservé à l'équipe Guesto.");
}

/** Traduit les erreurs Auth Supabase les plus courantes en français. */
function humanizeAuthError(message: string): string {
  const m = message.toLowerCase();
  if (m.includes("already been registered") || m.includes("already registered") || m.includes("duplicate"))
    return "Un compte existe déjà avec cet e-mail.";
  if (m.includes("password")) return "Mot de passe trop faible (6 caractères minimum).";
  if (m.includes("service_role") || m.includes("SUPABASE_SERVICE_ROLE_KEY")) return message;
  return `Opération refusée : ${message}`;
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
 * Crée un compte propriétaire (accès back-office) + son restaurant.
 * L'owner se connecte ensuite sur /admin/login avec l'e-mail et le mot de passe
 * définis ici.
 */
export async function createRestaurantAccount(
  _prev: AccountState,
  formData: FormData,
): Promise<AccountState> {
  await requireAdminSession();

  const name = String(formData.get("name") ?? "").trim();
  const city = String(formData.get("city") ?? "").trim();
  const ownerName = String(formData.get("ownerName") ?? "").trim();
  const email = String(formData.get("email") ?? "").trim().toLowerCase();
  const password = String(formData.get("password") ?? "");
  const slug = slugify(String(formData.get("slug") ?? "").trim() || name);

  if (!name) return { error: "Le nom du restaurant est requis." };
  if (!slug) return { error: "Nom de restaurant invalide (slug vide)." };
  if (!/.+@.+\..+/.test(email)) return { error: "E-mail invalide." };
  if (password.length < 6) return { error: "Mot de passe : 6 caractères minimum." };

  let admin;
  try {
    admin = createAdminClient();
  } catch (e) {
    return { error: (e as Error).message };
  }

  // 1) Compte Auth (le trigger crée le profil avec le rôle owner).
  const { data: created, error: authError } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { role: "owner", full_name: ownerName || name },
  });
  if (authError || !created.user) return { error: humanizeAuthError(authError?.message ?? "création impossible") };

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
  return { ok: `Compte restaurant créé — l'owner peut se connecter avec ${email}.` };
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
  if (authError || !created.user) return { error: humanizeAuthError(authError?.message ?? "création impossible") };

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

  const { error } = await admin.auth.admin.updateUserById(userId, patch);
  if (error) return { error: humanizeAuthError(error.message) };

  // Garde profiles.email cohérent avec l'e-mail de connexion.
  if (patch.email) await admin.from("profiles").update({ email: patch.email }).eq("id", userId);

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
  if (error) return { error: humanizeAuthError(error.message) };

  revalidatePath("/superadmin/restaurants");
  revalidatePath("/superadmin/serveurs");
  revalidatePath("/superadmin");
  return { ok: "Compte supprimé." };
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
