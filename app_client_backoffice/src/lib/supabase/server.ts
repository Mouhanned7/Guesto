import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";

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
