import { NextResponse, type NextRequest } from "next/server";
import { createClient } from "@/lib/supabase/server";

/**
 * Retour OAuth (Google → Supabase → ici).
 *
 * Échange le `code` contre une session posée en cookies, puis renvoie vers
 * `next` (par défaut /menu).
 *
 * En cas d'échec, la RAISON est transmise à /connexion (`?erreur=…`) et
 * affichée à l'écran. Sans cela, un échec renvoyait sur la page de connexion
 * sans le moindre message : impossible de savoir si le provider est désactivé,
 * si l'URL de redirection est refusée, ou si l'utilisateur a simplement annulé.
 */
export async function GET(request: NextRequest) {
  const { searchParams, origin } = new URL(request.url);
  const code = searchParams.get("code");
  const rawNext = searchParams.get("next") ?? "/menu";
  // Sécurité anti open-redirect : uniquement des chemins internes.
  const next = rawNext.startsWith("/") && !rawNext.startsWith("//") ? rawNext : "/menu";

  const fail = (message: string) =>
    NextResponse.redirect(`${origin}/connexion?erreur=${encodeURIComponent(message)}`);

  // 1. Google (ou Supabase) a refusé AVANT même de délivrer un code.
  const oauthError = searchParams.get("error");
  if (oauthError) {
    const description = searchParams.get("error_description") ?? "";
    // L'utilisateur a fermé la fenêtre Google : ce n'est pas une panne.
    if (oauthError === "access_denied") return NextResponse.redirect(`${origin}/connexion`);
    return fail(description || oauthError);
  }

  // 2. Retour sans code : lien ouvert directement, ou configuration incomplète.
  if (!code) return fail("Retour de connexion incomplet — réessayez.");

  // 3. Échange du code contre une session.
  const supabase = await createClient();
  const { data, error } = await supabase.auth.exchangeCodeForSession(code);
  if (error) {
    // « PKCE code verifier not found » : le cookie verifier posé au départ de
    // la connexion est introuvable au retour. Deux cas très différents — on
    // les distingue en inspectant les cookies reçus, et on nomme l'adresse
    // d'atterrissage pour rendre le diagnostic vérifiable d'un coup d'œil.
    if (/code verifier/i.test(error.message)) {
      const host = new URL(request.url).host;
      const hasVerifier = request.cookies
        .getAll()
        .some((c) => c.name.startsWith("sb-") && c.name.includes("code-verifier"));

      if (!hasVerifier) {
        return fail(
          `Le retour Google est arrivé sur « ${host} » mais le cookie de départ ` +
            "n'y est pas. Causes possibles : la connexion a été lancée depuis une " +
            "AUTRE adresse (localhost vs IP vs domaine — utilisez la même de bout " +
            "en bout et vérifiez qu'elle figure dans les Redirect URLs Supabase), " +
            "navigation privée qui a jeté le cookie, ou app installée sur iPhone " +
            "(ouvrez plutôt le site dans Safari pour vous connecter).",
        );
      }
      // Cookie présent mais échange refusé : le code a déjà été consommé
      // (page de retour rechargée, double clic, préchargement du lien).
      return fail(
        "Ce lien de retour a déjà été utilisé (page rechargée ou double clic). " +
          "Relancez une connexion complète depuis « Continuer avec Google ».",
      );
    }
    return fail(error.message);
  }

  await syncGoogleProfile(supabase, data.user);

  return NextResponse.redirect(`${origin}${next}`);
}

/**
 * Recopie la PHOTO et le NOM du compte Google dans `profiles`.
 *
 * Le trigger `handle_new_user` ne s'exécute qu'à la CRÉATION du compte Auth.
 * Or le parcours normal du client est : session anonyme (au premier ajout au
 * panier) → liaison Google via `linkIdentity`, qui MET À JOUR la ligne
 * existante. Le trigger ne tourne donc pas, et le profil restait sans photo
 * ni nom réel.
 *
 * On ne remplit que les champs VIDES : un client qui a choisi sa propre photo
 * ou renommé son profil depuis /profil ne doit pas la voir écrasée à chaque
 * reconnexion.
 */
async function syncGoogleProfile(
  supabase: Awaited<ReturnType<typeof createClient>>,
  user: { id: string; email?: string | null; user_metadata?: Record<string, unknown> } | null,
) {
  if (!user) return;
  const meta = user.user_metadata ?? {};
  const pick = (...keys: string[]) => {
    for (const k of keys) {
      const v = meta[k];
      if (typeof v === "string" && v.trim()) return v.trim();
    }
    return null;
  };

  // Google expose la photo sous `avatar_url` ou `picture` selon le flux.
  const avatar = pick("avatar_url", "picture");
  const name = pick("full_name", "name");
  if (!avatar && !name) return;

  const { data: profile } = await supabase
    .from("profiles")
    .select("full_name, avatar_url")
    .eq("id", user.id)
    .maybeSingle();

  const patch: Record<string, string> = {};
  if (avatar && !profile?.avatar_url) patch.avatar_url = avatar;
  if (name && !profile?.full_name) patch.full_name = name;
  if (user.email) patch.email = user.email;
  if (!Object.keys(patch).length) return;

  await supabase.from("profiles").update(patch).eq("id", user.id);
}
