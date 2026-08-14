import { cookies } from "next/headers";
import { createClient } from "@/lib/supabase/server";

/**
 * Ferme la session de CET appareil, quoi qu'il arrive.
 *
 * `supabase.auth.signOut()` appelle l'API Auth : quand le jeton est déjà
 * expiré ou révoqué côté Supabase, elle répond 403 et supabase-js LÈVE
 * (`session_not_found`, `Invalid Refresh Token`). Dans une Server Function,
 * cette exception remonte jusqu'à la frontière d'erreur : l'utilisateur qui
 * voulait simplement sortir tombait sur « Une erreur est survenue » — et
 * restait connecté, puisque les cookies n'avaient pas été nettoyés.
 *
 * D'où les deux garde-fous :
 *   1. `scope: "local"` — on ferme la session ici, sans exiger que le serveur
 *      révoque les autres appareils (c'est ce qu'attend un bouton « se
 *      déconnecter » sur une tablette de salle) ;
 *   2. purge des cookies `sb-*` en toutes circonstances — se déconnecter ne
 *      doit jamais dépendre du réseau.
 *
 * Ne fait AUCUNE redirection : l'appelant décide où atterrir (et `redirect()`
 * doit rester hors de tout try/catch, sinon son signal est avalé).
 */
export async function signOutEverywhereLocal(): Promise<void> {
  try {
    const supabase = await createClient();
    await supabase.auth.signOut({ scope: "local" });
  } catch {
    // Session déjà invalide côté Supabase : rien à révoquer, on nettoie.
  }

  try {
    const jar = await cookies();
    for (const c of jar.getAll()) {
      if (c.name.startsWith("sb-")) jar.delete(c.name);
    }
  } catch {
    // Appelé hors d'un contexte autorisé à écrire des cookies.
  }
}
