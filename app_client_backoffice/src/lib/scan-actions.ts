"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { publicClient } from "@/lib/supabase/public";
import {
  SCAN_RESTAURANT_COOKIE,
  SCAN_TABLE_COOKIE,
  SCAN_COOKIE_MAX_AGE,
} from "@/lib/scan-context";
import { REMOTE_TABLE_LABEL } from "@/lib/qr-config";

/**
 * Entrer dans un restaurant SANS avoir scanné son QR.
 *
 * C'est le rattrapage de l'écran de choix : le contexte de scan est absent ou
 * périmé (cookie expiré au bout de 8 h, lien ouvert sans passer par `/t/`,
 * QR d'un établissement supprimé), et plutôt que de laisser l'app tomber sur
 * « Restaurant introuvable », on laisse le convive désigner sa maison.
 *
 * Les cookies posés ici sont EXACTEMENT ceux de la route `/t/<jeton>` : la
 * suite de l'application ne fait aucune différence entre un QR scanné et un
 * restaurant choisi à la main.
 */
export async function entrerDansRestaurant(formData: FormData) {
  const slug = String(formData.get("slug") ?? "").trim();
  if (!slug) return;

  const { data: resto } = await publicClient
    .from("restaurants")
    .select("id, slug")
    .eq("slug", slug)
    .maybeSingle();
  if (!resto) return;

  // Table « En ligne » : la table virtuelle des liens partagés. Elle donne un
  // contexte de commande complet à quelqu'un qui n'est pas attablé. Absente,
  // on pose quand même le restaurant — le convive voit la carte, et le premier
  // QR scanné lui rendra sa vraie table.
  const { data: table } = await publicClient
    .from("tables")
    .select("label")
    .eq("restaurant_id", resto.id as string)
    .eq("label", REMOTE_TABLE_LABEL)
    .maybeSingle();

  const store = await cookies();
  const options = {
    path: "/",
    maxAge: SCAN_COOKIE_MAX_AGE,
    sameSite: "lax" as const,
    httpOnly: false, // lisible côté client, comme pour un QR scanné
  };
  store.set(SCAN_RESTAURANT_COOKIE, resto.slug as string, options);
  if (table?.label) store.set(SCAN_TABLE_COOKIE, table.label as string, options);

  // HORS de tout try/catch : `redirect()` passe par une exception
  // (NEXT_REDIRECT) qu'un bloc de rattrapage avalerait.
  redirect("/bienvenue");
}
