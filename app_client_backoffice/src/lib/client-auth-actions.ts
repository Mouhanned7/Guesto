"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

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

/** Déconnexion côté client → retour à l'écran de connexion. */
export async function clientLogout(): Promise<void> {
  const supabase = await createClient();
  await supabase.auth.signOut();
  redirect("/connexion");
}
