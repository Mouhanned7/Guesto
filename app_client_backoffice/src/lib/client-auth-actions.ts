"use server";

import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { signOutEverywhereLocal } from "@/lib/sign-out";

/**
 * Authentification client (App Client) via Supabase Auth.
 * Contrairement au login owner (auth-actions.ts), aucune garde de rôle :
 * tout client email/mot de passe ou Google est accepté, destination /menu.
 */

export type AuthState = { error?: string };

export async function clientLogin(_prev: AuthState, formData: FormData): Promise<AuthState> {
  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("password") ?? "");

  if (!email || !password) return { error: "Renseignez votre email et votre mot de passe." };

  const supabase = await createClient();
  const { data, error } = await supabase.auth.signInWithPassword({ email, password });
  if (error || !data.user) return { error: "Email ou mot de passe incorrect." };

  redirect("/menu");
}

export async function clientSignup(_prev: AuthState, formData: FormData): Promise<AuthState> {
  const fullName = String(formData.get("full_name") ?? "").trim();
  const email = String(formData.get("email") ?? "").trim();
  const phone = String(formData.get("phone") ?? "").trim();
  const password = String(formData.get("password") ?? "");

  if (!fullName) return { error: "Indiquez votre nom." };
  if (!email) return { error: "Indiquez votre email." };
  if (password.length < 6) return { error: "Le mot de passe doit faire au moins 6 caractères." };

  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: { data: { full_name: fullName, phone } },
  });

  if (error) {
    const msg = error.message.toLowerCase();
    if (msg.includes("registered") || msg.includes("already")) {
      return { error: "Un compte existe déjà avec cet email." };
    }
    if (msg.includes("password")) return { error: "Mot de passe trop faible (min. 6 caractères)." };
    return { error: "Inscription impossible. Réessayez." };
  }

  // Si la confirmation email est désactivée, une session est déjà active → /menu.
  // Sinon (confirmation activée), aucune session : on invite à vérifier l'email.
  if (!data.session) {
    return { error: "Compte créé. Vérifiez votre email pour activer votre compte." };
  }

  redirect("/menu");
}

/**
 * Met à jour le nom et/ou la photo du client depuis /profil.
 * Crée une session anonyme si besoin (le client sans compte peut personnaliser
 * son profil, puis le convertir en compte Google plus tard). La photo est
 * envoyée dans le bucket public `avatars` (dossier = id utilisateur).
 */
export async function updateClientProfile(formData: FormData): Promise<AuthState> {
  const fullName = String(formData.get("full_name") ?? "").trim();
  const avatarFile = formData.get("avatar");

  const supabase = await createClient();
  let {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    const { data, error } = await supabase.auth.signInAnonymously();
    if (error || !data.user) return { error: "Session impossible — réessayez." };
    user = data.user;
  }

  const fields: { full_name?: string; avatar_url?: string } = {};
  if (fullName) fields.full_name = fullName;

  if (avatarFile instanceof File && avatarFile.size > 0) {
    if (avatarFile.size > 5 * 1024 * 1024) return { error: "Photo trop lourde (max 5 Mo)." };
    const ext = (avatarFile.name.split(".").pop() || "jpg").toLowerCase();
    const path = `${user.id}/avatar-${Date.now()}.${ext}`;
    const { error: upError } = await supabase.storage
      .from("avatars")
      .upload(path, avatarFile, { contentType: avatarFile.type || "image/jpeg", upsert: true });
    if (upError) return { error: `Upload de la photo impossible : ${upError.message}` };
    fields.avatar_url = supabase.storage.from("avatars").getPublicUrl(path).data.publicUrl;
  }

  if (Object.keys(fields).length === 0) return { error: "Rien à enregistrer." };

  const { error } = await supabase.from("profiles").update(fields).eq("id", user.id);
  if (error) return { error: `Enregistrement impossible : ${error.message}` };

  revalidatePath("/profil");
  revalidatePath("/menu");
  return {};
}

/** Déconnexion côté client → retour à l'écran de connexion. */
export async function clientLogout(): Promise<void> {
  await signOutEverywhereLocal();
  redirect("/connexion");
}

/**
 * Continuer sans compte : session anonyme Supabase (panier/favoris rattachés
 * à une identité stable), puis direction le menu. Si les connexions anonymes
 * sont désactivées sur le projet, on continue quand même — l'app fonctionne
 * en invité sans session et en recréera une au premier ajout au panier.
 */
export async function continueAsGuest(): Promise<void> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) await supabase.auth.signInAnonymously().catch(() => null);
  redirect("/menu");
}
