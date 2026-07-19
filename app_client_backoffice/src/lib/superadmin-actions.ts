"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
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
