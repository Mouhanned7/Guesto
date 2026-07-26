-- ============================================================
-- Guesto — Realtime : publication complète
-- ------------------------------------------------------------
-- Les notifications et mises à jour « en direct » des trois apps reposent sur
-- la publication `supabase_realtime`. Une table absente de cette publication
-- n'émet AUCUN événement : l'écran concerné semble figé (cloche du
-- back-office muette, liste de commandes qui ne bouge pas…) alors que le code
-- est correct.
--
-- Ce patch (ré-exécutable sans risque) garantit que TOUTES les tables dont les
-- apps ont besoin y figurent :
--
--   orders                    cycle de vie des commandes (3 apps)
--   order_items               articles ajoutés/retirés
--   notifications             cloche back-office + alertes App Serveur
--   tables                    plan de salle (QR, activation)
--   payments                  encaissements
--   server_restaurant_links   invitations d'équipe
--   chat_messages             chat client ↔ serveur
--   servers                   décision de vérification d'identité
--
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- ============================================================

do $$
declare
  t text;
begin
  foreach t in array array[
    'orders',
    'order_items',
    'notifications',
    'tables',
    'payments',
    'server_restaurant_links',
    'chat_messages',
    'servers'
  ]
  loop
    -- Table absente du schéma (patch non appliqué) → on passe.
    if to_regclass('public.' || t) is null then
      raise notice 'Table % absente — ignorée.', t;
      continue;
    end if;

    -- Déjà publiée → rien à faire.
    if exists (
      select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = t
    ) then
      raise notice 'Table % déjà publiée en Realtime.', t;
      continue;
    end if;

    execute format('alter publication supabase_realtime add table public.%I', t);
    raise notice 'Table % ajoutée à la publication Realtime.', t;
  end loop;
end $$;

-- Vérification — doit lister les 8 tables ci-dessus :
--   select tablename from pg_publication_tables
--    where pubname = 'supabase_realtime' and schemaname = 'public'
--    order by tablename;
