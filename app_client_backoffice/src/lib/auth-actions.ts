"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { signOutEverywhereLocal } from "@/lib/sign-out";

export type LoginState = { error?: string };

/**
 * Connexion propriétaire via Supabase Auth. Seuls les profils `owner`
 * entrent dans le back-office — un client ou un serveur est refusé.
 */
export async function login(_prev: LoginState, formData: FormData): Promise<LoginState> {
  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("password") ?? "");

  const supabase = await createClient();
  const { data, error } = await supabase.auth.signInWithPassword({ email, password });

  if (error || !data.user) {
    return { error: "Email ou mot de passe incorrect." };
  }

  const { data: profile } = await supabase
    .from("profiles")
    .select("role")
    .eq("id", data.user.id)
    .single();

  if (profile?.role !== "owner") {
    await supabase.auth.signOut();
    return { error: "Ce compte n'est pas un compte propriétaire." };
  }

  redirect("/admin");
}

/** Déconnexion et retour à l'écran de connexion. */
export async function logout(): Promise<void> {
  await signOutEverywhereLocal();
  redirect("/admin/login");
}
