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
 *
 * `?next=/produit/<slug>` change la destination APRÈS la pose des cookies :
 * c'est ce qui permet à un QR collé sur une vitrine ou un flyer d'ouvrir
 * directement la fiche d'un plat, contexte du restaurant déjà en place.
 *
 * DESTINATION STRICTEMENT INTERNE : on n'accepte qu'un chemin commençant par
 * `/`, jamais `//` ni `/\`. Sans ce filtre, `?next=//exemple.tn` ferait de ce
 * QR une redirection ouverte vers un site tiers — une jolie machine à
 * hameçonnage, signée par notre domaine.
 */
function destinationSure(brut: string | null): string | null {
  if (!brut || !brut.startsWith("/")) return null;
  if (brut.startsWith("//") || brut.startsWith("/\\")) return null;
  return brut;
}
export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ token: string }> },
) {
  const { token } = await params;
  const { origin, searchParams } = new URL(request.url);
  const suite = destinationSure(searchParams.get("next"));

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

  const response = NextResponse.redirect(`${origin}${suite ?? "/bienvenue"}`);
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
