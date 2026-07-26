import { createClient as createSupabaseClient, type SupabaseClient } from "@supabase/supabase-js";

/**
 * Client Supabase à privilèges élevés (clé `service_role`).
 *
 * Réservé aux opérations que la clé anon + RLS ne peuvent pas faire :
 * créer un compte Auth avec e-mail + mot de passe (`auth.admin.createUser`),
 * changer ces identifiants ou supprimer un compte. Le superadmin l'utilise
 * pour provisionner les accès restaurant (back-office) et serveur.
 *
 * ⚠️ La clé service_role contourne toute la RLS : ce module ne doit JAMAIS être
 * importé depuis un composant client. On garde donc l'appelant responsable de
 * vérifier la session admin AVANT d'appeler ces fonctions (cf. requireAdmin()).
 *
 * La clé se configure dans `.env` :
 *   SUPABASE_SERVICE_ROLE_KEY=... (Supabase → Project Settings → API → service_role)
 */
export function createAdminClient(): SupabaseClient {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

  if (!url || !serviceKey) {
    throw new Error(
      "Clé service_role manquante : ajoutez SUPABASE_SERVICE_ROLE_KEY dans .env " +
        "(Supabase → Project Settings → API → service_role) puis redémarrez le serveur.",
    );
  }

  // Pas de session cookie ici : ce client est stateless et n'agit jamais au nom
  // d'un utilisateur. On désactive donc la persistance/refresh de session.
  return createSupabaseClient(url, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}
