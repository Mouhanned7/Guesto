import { NextResponse, type NextRequest } from "next/server";
import { createClient } from "@/lib/supabase/server";

/**
 * Retour OAuth (Google/Apple → Supabase → ici).
 * Échange le `code` contre une session posée en cookies, puis renvoie vers
 * `next` (par défaut /menu). En cas d'échec → /connexion.
 */
export async function GET(request: NextRequest) {
  const { searchParams, origin } = new URL(request.url);
  const code = searchParams.get("code");
  const rawNext = searchParams.get("next") ?? "/menu";
  // Sécurité anti open-redirect : uniquement des chemins internes.
  const next = rawNext.startsWith("/") && !rawNext.startsWith("//") ? rawNext : "/menu";

  if (code) {
    const supabase = await createClient();
    const { error } = await supabase.auth.exchangeCodeForSession(code);
    if (!error) {
      return NextResponse.redirect(`${origin}${next}`);
    }
  }

  return NextResponse.redirect(`${origin}/connexion`);
}
