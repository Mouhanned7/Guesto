import { createClient } from "@/lib/supabase/server";

export type Session = { userId: string; email: string; role: string };

/**
 * Session Supabase courante côté serveur (Server Components / layouts).
 * `getUser()` revalide le JWT auprès de Supabase — pas de confiance aveugle
 * dans le cookie. Retourne null sans session valide.
 */
export async function getSession(): Promise<Session | null> {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) return null;

  const { data: profile } = await supabase
    .from("profiles")
    .select("role")
    .eq("id", user.id)
    .single();

  return { userId: user.id, email: user.email ?? "", role: profile?.role ?? "client" };
}

/** Session valide ET rôle owner — pour la défense en profondeur du panel. */
export async function getOwnerSession(): Promise<Session | null> {
  const session = await getSession();
  return session?.role === "owner" ? session : null;
}
