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
 * La clé se configure dans `.env.local` (JAMAIS dans `.env`, versionné) :
 *   SUPABASE_SERVICE_ROLE_KEY=sb_secret_...
 *   (Supabase → Project Settings → API Keys → Secret keys)
 */
export function createAdminClient(): SupabaseClient {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  const publicKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? "";

  if (!url || !serviceKey) {
    throw new Error(
      "Clé secrète manquante : ajoutez SUPABASE_SERVICE_ROLE_KEY dans .env.local " +
        "(Supabase → Project Settings → API Keys → Secret keys) puis redémarrez le serveur.",
    );
  }

  // Supabase propose DEUX générations de clés, incompatibles entre elles :
  //   • héritée  : JWT « eyJ… » (anon / service_role)
  //   • actuelle : « sb_publishable_… » / « sb_secret_… »
  // Activer la seconde DÉSACTIVE la première. Le symptôme est alors un
  // « Invalid API key » renvoyé par l'API, qui ne dit rien de la cause — et
  // qui n'apparaît qu'au moment d'un create/update de compte, longtemps après
  // la mise en place. On tranche ici, où le diagnostic est évident.
  if (publicKey.startsWith("sb_publishable_") && serviceKey.startsWith("eyJ")) {
    throw new Error(
      "Clés Supabase incohérentes : la clé publique est de la nouvelle génération " +
        "(sb_publishable_…) mais SUPABASE_SERVICE_ROLE_KEY est une ancienne clé JWT (eyJ…), " +
        "désormais désactivée. Remplacez-la par la clé secrète « sb_secret_… » " +
        "(Supabase → Project Settings → API Keys → Secret keys), puis redémarrez le serveur.",
    );
  }

  // Pas de session cookie ici : ce client est stateless et n'agit jamais au nom
  // d'un utilisateur. On désactive donc la persistance/refresh de session.
  return createSupabaseClient(url, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}
