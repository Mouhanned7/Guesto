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
    // site/ : le site vitrine statique (public/site) — que des fichiers, aucune
    // session à rafraîchir. Sans cette exclusion, chaque image et chaque vidéo
    // de la page d'accueil déclencherait un aller-retour Supabase Auth.
    // app/ : l'APK de l'App Serveur (public/app) — un fichier de 54 Mo n'a
    // pas besoin d'un rafraîchissement de session avant de partir.
    "/((?!_next/static|_next/image|favicon.ico|images/|assets/|icons/|site/|app/|manifest.webmanifest|admin/theme-preview).*)",
  ],
};

export async function proxy(request: NextRequest): Promise<NextResponse> {
  let supabaseResponse = NextResponse.next({ request });

  const { pathname, searchParams } = request.nextUrl;

  // Domaine canonique en production : le cookie PKCE (code verifier) est posé
  // sur l'hôte qui LANCE la connexion Google. Si le retour atterrit sur
  // l'autre variante (guesto-service.com vs www.guesto-service.com), le
  // cookie est invisible et l'échange échoue « PKCE code verifier not found ».
  // On force donc www partout — les cookies (session, panier, verifier)
  // vivent sur un seul hôte.
  const host = request.headers.get("host") ?? "";
  if (host === "guesto-service.com") {
    const canonical = new URL(request.url);
    canonical.host = "www.guesto-service.com";
    return NextResponse.redirect(canonical, 308);
  }

  // Retour OAuth atterri AILLEURS que sur /auth/callback.
  //
  // Quand l'URL demandée (`redirectTo`) n'est pas déclarée dans Supabase
  // (Authentication → URL Configuration → Redirect URLs), Supabase ignore la
  // demande et retombe sur le « Site URL » : le code arrive alors sur `/?code=…`
  // et personne ne l'échange — la connexion échoue en silence.
  // On le réachemine vers la route prévue, qui sait le traiter.
  if (pathname !== "/auth/callback" && searchParams.has("code")) {
    const target = new URL("/auth/callback", request.url);
    target.searchParams.set("code", searchParams.get("code")!);
    // On repart vers la page d'origine si ce n'était pas la racine.
    target.searchParams.set("next", pathname === "/" ? "/menu" : pathname);
    return NextResponse.redirect(target);
  }

  const isAdminRoute = pathname === "/admin" || pathname.startsWith("/admin/");
  const isLoginRoute = pathname === "/admin/login";
  // Back-office équipe Guesto (superadmin) — même mécanique que /admin.
  const isSuperRoute = pathname === "/superadmin" || pathname.startsWith("/superadmin/");
  const isSuperLogin = pathname === "/superadmin/login";

  // Visiteur sans cookie de session Supabase (client anonyme qui scanne le
  // QR) : rien à rafraîchir → on évite l'aller-retour réseau vers Supabase
  // Auth à chaque navigation. La garde admin reste correcte : pas de cookie
  // = pas de session.
  // Le cookie `sb-…-auth-token-code-verifier` (PKCE, posé le temps de
  // l'aller-retour Google) n'est PAS une session : on l'exclut du test.
  const hasAuthCookie = request.cookies
    .getAll()
    .some(
      (c) =>
        c.name.startsWith("sb-") &&
        c.name.includes("auth-token") &&
        !c.name.includes("code-verifier"),
    );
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

  // Routes client (non-staff) : aucune garde d'accès ici — la session ne sert
  // qu'aux données personnelles (panier, points). getSession() lit le cookie
  // et ne touche le réseau QUE si le jeton d'accès est expiré (refresh),
  // contrairement à getUser() qui interroge Supabase Auth à chaque
  // navigation ; c'est ce qui rendait chaque transition ~100-400 ms plus
  // lente dès qu'une session anonyme existait (créée au 1er ajout au panier).
  if (!isAdminRoute && !isSuperRoute) {
    const { error: refreshError } = await supabase.auth.getSession();
    if (refreshError) {
      // Refresh token mort : on purge les cookies Supabase (cf. commentaire
      // ci-dessous) — le client redevient un simple visiteur. SAUF le cookie
      // PKCE `code-verifier` : s'il est là, un aller-retour Google est en
      // cours (linkIdentity depuis une session expirée, par exemple) et le
      // supprimer ferait échouer l'échange du code au retour.
      const cleaned = NextResponse.next({ request });
      request.cookies
        .getAll()
        .filter((c) => c.name.startsWith("sb-") && !c.name.includes("code-verifier"))
        .forEach((c) => cleaned.cookies.delete(c.name));
      return cleaned;
    }
    return supabaseResponse;
  }

  // Routes staff (/admin, /superadmin).
  //
  // `getSession()` et non `getUser()` : le second interroge Supabase Auth par
  // le réseau à CHAQUE requête — navigation, préchargement de lien, POST de
  // Server Action, rafraîchissement RSC. Depuis la salle, cet aller-retour
  // coûte 250 à 400 ms, payés avant même que la page ne commence à charger,
  // et le survol d'une barre latérale de huit liens en déclenche huit.
  //
  // Ce n'est PAS un affaiblissement de la garde : un cookie falsifié ne
  // passerait ni le `getSession()` du layout du panel (qui, lui, valide le
  // jeton auprès de Supabase avant de rendre quoi que ce soit), ni la RLS —
  // aucune donnée n'est lisible sans un JWT signé valide. Le contrôle fait
  // ici est un aiguillage : envoyer un visiteur sans session vers l'écran de
  // connexion plutôt que de lui faire rendre un panel vide.
  //
  // IMPORTANT : pas de code entre createServerClient et l'appel — le refresh
  // du token se joue ici.
  const {
    data: { session },
    error: authError,
  } = await supabase.auth.getSession();
  const user = session?.user ?? null;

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
    // Même exception que côté client : ne jamais purger le cookie PKCE
    // `code-verifier`, sous peine de casser un aller-retour Google en cours.
    const cleaned = NextResponse.next({ request });
    request.cookies
      .getAll()
      .filter((c) => c.name.startsWith("sb-") && !c.name.includes("code-verifier"))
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
