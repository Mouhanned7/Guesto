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
  matcher: [
    // admin/theme-preview : maquette statique de l'aperçu du thème (aucune
    // donnée sensible, pilotée par query params) — exclue pour éviter un
    // aller-retour Supabase Auth à chaque réglage de couleur dans l'éditeur.
    "/((?!_next/static|_next/image|favicon.ico|images/|assets/|icons/|manifest.webmanifest|admin/theme-preview).*)",
  ],
};

export async function proxy(request: NextRequest): Promise<NextResponse> {
  let supabaseResponse = NextResponse.next({ request });

  const { pathname } = request.nextUrl;
  const isAdminRoute = pathname === "/admin" || pathname.startsWith("/admin/");
  const isLoginRoute = pathname === "/admin/login";
  // Back-office équipe Guesto (superadmin) — même mécanique que /admin.
  const isSuperRoute = pathname === "/superadmin" || pathname.startsWith("/superadmin/");
  const isSuperLogin = pathname === "/superadmin/login";

  // Visiteur sans cookie de session Supabase (client anonyme qui scanne le
  // QR) : rien à rafraîchir → on évite l'aller-retour réseau vers Supabase
  // Auth à chaque navigation. La garde admin reste correcte : pas de cookie
  // = pas de session.
  const hasAuthCookie = request.cookies
    .getAll()
    .some((c) => c.name.startsWith("sb-") && c.name.includes("auth-token"));
  if (!hasAuthCookie) {
    if (isAdminRoute && !isLoginRoute) {
      return NextResponse.redirect(new URL("/admin/login", request.url));
    }
    if (isSuperRoute && !isSuperLogin) {
      return NextResponse.redirect(new URL("/superadmin/login", request.url));
    }
    return supabaseResponse;
  }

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
    error: authError,
  } = await supabase.auth.getUser();

  // Session irrécupérable : le jeton d'accès ET le refresh token sont périmés
  // (onglet resté ouvert plusieurs jours, session anonyme expirée, compte
  // supprimé…). Le cookie survit et empoisonne CHAQUE requête suivante, qui
  // échoue en « JWT expired » — l'app entière semble cassée.
  //
  // On purge donc les cookies Supabase pour repartir propre : le client
  // redevient un simple visiteur (une nouvelle session anonyme sera créée au
  // premier ajout au panier) et le staff est renvoyé vers sa page de
  // connexion par les gardes ci-dessous.
  if (authError && !user) {
    const cleaned = NextResponse.next({ request });
    request.cookies
      .getAll()
      .filter((c) => c.name.startsWith("sb-"))
      .forEach((c) => cleaned.cookies.delete(c.name));

    if (isAdminRoute && !isLoginRoute) {
      const to = NextResponse.redirect(new URL("/admin/login", request.url));
      cleaned.cookies.getAll().forEach((c) => to.cookies.set(c));
      return to;
    }
    if (isSuperRoute && !isSuperLogin) {
      const to = NextResponse.redirect(new URL("/superadmin/login", request.url));
      cleaned.cookies.getAll().forEach((c) => to.cookies.set(c));
      return to;
    }
    return cleaned;
  }

  const redirectTo = (path: string) => {
    const response = NextResponse.redirect(new URL(path, request.url));
    // Conserver les cookies de session posés pendant ce passage.
    supabaseResponse.cookies.getAll().forEach((c) => response.cookies.set(c));
    return response;
  };

  if (isLoginRoute && user) return redirectTo("/admin");
  if (isAdminRoute && !isLoginRoute && !user) return redirectTo("/admin/login");
  if (isSuperLogin && user) return redirectTo("/superadmin");
  if (isSuperRoute && !isSuperLogin && !user) return redirectTo("/superadmin/login");

  return supabaseResponse;
}
