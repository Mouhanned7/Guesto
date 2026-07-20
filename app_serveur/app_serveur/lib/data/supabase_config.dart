/// Configuration Supabase — projet commun de l'équipe Guesto.
///
/// Ces deux valeurs sont PUBLIQUES (mêmes que le `.env` de l'app Next.js) :
/// l'anon key est protégée par les policies RLS côté base. Jamais de clé
/// secrète (`sb_secret_...`) ici.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://jrbirsjowuktpvaympgr.supabase.co';
  static const String anonKey =
      'sb_publishable_nV2j7YAz9TW1qhSrmDFqVg_PNR2FZFH';
}
