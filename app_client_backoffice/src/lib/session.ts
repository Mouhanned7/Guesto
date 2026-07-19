import { cache } from "react";
import { createClient, getAuthUser } from "@/lib/supabase/server";

export type Session = { userId: string; email: string; role: string };

/**
 * Session Supabase courante côté serveur (Server Components / layouts).
 * Le JWT est revalidé auprès de Supabase via `getAuthUser()` (dédupliqué par
 * requête) — pas de confiance aveugle dans le cookie. cache() : le layout et
 * la page partagent la même résolution de session/rôle. Null sans session.
 */
export const getSession = cache(async (): Promise<Session | null> => {
  const user = await getAuthUser();
  if (!user) return null;

  const supabase = await createClient();
  const { data: profile } = await supabase
    .from("profiles")
    .select("role")
    .eq("id", user.id)
    .single();

  return { userId: user.id, email: user.email ?? "", role: profile?.role ?? "client" };
});

/** Session valide ET rôle owner — pour la défense en profondeur du panel. */
export async function getOwnerSession(): Promise<Session | null> {
  const session = await getSession();
  return session?.role === "owner" ? session : null;
}

/** Session valide ET rôle admin (équipe Guesto) — garde du superadmin. */
export async function getAdminSession(): Promise<Session | null> {
  const session = await getSession();
  return session?.role === "admin" ? session : null;
}
