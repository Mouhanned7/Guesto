import { createClient } from "@supabase/supabase-js";

/**
 * Client Supabase ANONYME, sans cookies ni session : réservé aux données
 * publiques (restaurant_summary, menu_categories…) lues sous RLS anon.
 *
 * Nécessaire pour unstable_cache : une fonction mise en cache ne peut pas
 * lire les cookies de la requête (API dynamique interdite dans un scope de
 * cache), et le résultat étant partagé entre visiteurs, il ne DOIT de toute
 * façon jamais dépendre de la session de l'un d'eux.
 */
export const publicClient = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
  {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
      detectSessionInUrl: false,
    },
  },
);
