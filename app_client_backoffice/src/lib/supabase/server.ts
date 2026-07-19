import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";
import { cache } from "react";

/**
 * Supabase client for Server Components, Server Functions and Route Handlers.
 * Session lives in cookies (@supabase/ssr) — RLS applies with the caller's JWT:
 * anonymous visitors read the public menu, the signed-in owner reads his own
 * restaurant's orders/servers, etc.
 */
export async function createClient() {
  const cookieStore = await cookies();

  return createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() {
          return cookieStore.getAll();
        },
        setAll(cookiesToSet) {
          try {
            cookiesToSet.forEach(({ name, value, options }) =>
              cookieStore.set(name, value, options),
            );
          } catch {
            // Called from a Server Component — safe to ignore, the proxy
            // refreshes the session cookie on navigation.
          }
        },
      },
    },
  );
}

/**
 * Utilisateur authentifié du rendu en cours, dédupliqué par requête HTTP :
 * `auth.getUser()` fait un aller-retour réseau vers Supabase Auth — sans ce
 * cache, chaque module data le refaisait pour la même page.
 */
export const getAuthUser = cache(async () => {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  return user;
});
