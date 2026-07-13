import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";

/**
 * Garde de route + rafraîchissement de session Supabase (Next 16 : `proxy`
 * remplace `middleware`, runtime Node.js par défaut).
 *
 * - Rafraîchit le token Supabase sur toutes les routes applicatives.
 * - `/admin/*` sans session → redirection `/admin/login`.
 * - `/admin/login` avec session → redirection `/admin`.
 *
 * Le layout du panel re-vérifie la session ET le rôle owner (défense en
 * profondeur) — le proxy seul ne suffit pas.
 */
export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|images/|assets/).*)"],
};

export async function proxy(request: NextRequest): Promise<NextResponse> {
  let supabaseResponse = NextResponse.next({ request });

  const supabase = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() {
          return request.cookies.getAll();
        },
        setAll(cookiesToSet) {
          cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value));
          supabaseResponse = NextResponse.next({ request });
          cookiesToSet.forEach(({ name, value, options }) =>
            supabaseResponse.cookies.set(name, value, options),
          );
        },
      },
    },
  );

  // IMPORTANT : pas de code entre createServerClient et getUser — le refresh
  // du token se joue ici.
  const {
    data: { user },
  } = await supabase.auth.getUser();

  const { pathname } = request.nextUrl;
  const isAdminRoute = pathname === "/admin" || pathname.startsWith("/admin/");
  const isLoginRoute = pathname === "/admin/login";

  const redirectTo = (path: string) => {
    const response = NextResponse.redirect(new URL(path, request.url));
    // Conserver les cookies de session posés pendant ce passage.
    supabaseResponse.cookies.getAll().forEach((c) => response.cookies.set(c));
    return response;
  };

  if (isLoginRoute && user) return redirectTo("/admin");
  if (isAdminRoute && !isLoginRoute && !user) return redirectTo("/admin/login");

  return supabaseResponse;
}
