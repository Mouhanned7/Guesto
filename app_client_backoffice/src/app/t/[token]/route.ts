import { NextResponse, type NextRequest } from "next/server";
import { createClient } from "@/lib/supabase/server";
import {
  SCAN_RESTAURANT_COOKIE,
  SCAN_TABLE_COOKIE,
  SCAN_COOKIE_MAX_AGE,
} from "@/lib/scan-context";

/**
 * Cible des QR codes posés sur les tables : /t/<qr_token>.
 *
 * Résout le jeton (unique par table) → restaurant + table, mémorise le
 * contexte dans des cookies, puis envoie le client sur l'écran d'accueil.
 * Aucune installation ni compte requis : c'est l'entrée normale de l'App
 * Client. Un jeton inconnu (QR périmé après régénération) renvoie vers
 * l'accueil avec un indicateur d'erreur plutôt qu'une page 404.
 */
export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ token: string }> },
) {
  const { token } = await params;
  const { origin } = new URL(request.url);

  const supabase = await createClient();
  const { data: table } = await supabase
    .from("tables")
    .select("label, is_active, restaurants!inner(slug)")
    .eq("qr_token", token)
    .maybeSingle();

  const restaurantSlug = (
    table?.restaurants as unknown as { slug: string } | null
  )?.slug;

  if (!table || !restaurantSlug) {
    // QR inconnu ou régénéré depuis le back-office → l'ancien autocollant
    // n'est plus valable.
    return NextResponse.redirect(`${origin}/bienvenue?qr=inconnu`);
  }

  const response = NextResponse.redirect(`${origin}/bienvenue`);
  const options = {
    path: "/",
    maxAge: SCAN_COOKIE_MAX_AGE,
    sameSite: "lax" as const,
    httpOnly: false, // lisible côté client pour l'affichage du n° de table
  };
  response.cookies.set(SCAN_RESTAURANT_COOKIE, restaurantSlug, options);
  response.cookies.set(SCAN_TABLE_COOKIE, table.label as string, options);
  return response;
}
