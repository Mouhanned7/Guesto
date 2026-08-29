-- ============================================================
-- Guesto — RELEVÉ COMPLET DE L'ARCHITECTURE SUPABASE
-- ------------------------------------------------------------
-- À quoi ça sert : le dossier contient ~50 patchs SQL appliqués À LA MAIN,
-- dans un ordre qui n'est écrit nulle part, et qui se redéfinissent entre eux.
-- On ne peut donc PAS déduire l'état de la production en lisant le dépôt.
-- Ce fichier interroge la BASE elle-même — la seule source de vérité.
--
-- ── Deux usages ────────────────────────────────────────────────────────────
--   · § 0     : la vraie COPIE restaurable (CLI Supabase / pg_dump) ;
--   · § 1-11  : l'INVENTAIRE lisible, à lancer depuis le SQL Editor du
--               dashboard — aucune installation nécessaire.
--
-- Chaque section se lance SEULE (sélectionnez-la, puis Run) : si l'une échoue,
-- les autres restent exploitables.
-- ============================================================


-- ============================================================
-- § 0. LA COPIE RESTAURABLE — en ligne de commande
-- ============================================================
-- Le SQL Editor donne un inventaire ; seul `pg_dump` produit un fichier qu'on
-- peut REJOUER pour recréer la base à l'identique. Depuis la racine du dépôt :
--
--   npx supabase login
--   npx supabase link --project-ref <ref>   -- <ref> : supabase.com/dashboard/project/<ref>
--
--   -- 1. Structure : tables, contraintes, index, fonctions, triggers, RLS
--   npx supabase db dump -f supabase/dump/schema.sql
--
--   -- 2. Rôles et permissions
--   npx supabase db dump -f supabase/dump/roles.sql --role-only
--
--   -- 3. Données (restaurants, menus, commandes…)
--   npx supabase db dump -f supabase/dump/data.sql --data-only
--
-- ⚠️ `data.sql` contient des DONNÉES PERSONNELLES (profils, téléphones,
--    commandes). À NE PAS commiter — `supabase/dump/` est dans .gitignore.
--
-- ⚠️ Ce dump ne couvre PAS :
--      · les secrets            → `npx supabase secrets list`
--      · les Edge Functions     → déjà versionnées (supabase/functions/)
--      · les fichiers du Storage → buckets product-media, restaurant-media,
--                                  avatars, id-cards : à copier séparément
--      · la configuration Auth  → fournisseurs OAuth, gabarits d'e-mails
-- ============================================================


-- ------------------------------------------------------------
-- § 1. Extensions installées
-- ------------------------------------------------------------
select extname as extension, extversion as version
  from pg_extension
 order by extname;


-- ------------------------------------------------------------
-- § 2. Types énumérés et leurs valeurs
--     (order_status, notif_kind, link_status, user_role…)
-- ------------------------------------------------------------
select t.typname as type,
       string_agg(e.enumlabel, ', ' order by e.enumsortorder) as valeurs
  from pg_type t
  join pg_enum e on e.enumtypid = t.oid
 where t.typnamespace = 'public'::regnamespace
 group by t.typname
 order by t.typname;


-- ------------------------------------------------------------
-- § 3. Tables et colonnes
-- ------------------------------------------------------------
select table_name as "table",
       ordinal_position as "n",
       column_name as colonne,
       data_type as type,
       is_nullable as nullable,
       column_default as defaut
  from information_schema.columns
 where table_schema = 'public'
 order by table_name, ordinal_position;


-- ------------------------------------------------------------
-- § 4. Contraintes (clés primaires et étrangères, CHECK, UNIQUE)
-- ------------------------------------------------------------
select rel.relname as "table",
       con.conname as contrainte,
       pg_get_constraintdef(con.oid) as definition
  from pg_constraint con
  join pg_class rel on rel.oid = con.conrelid
 where rel.relnamespace = 'public'::regnamespace
 order by rel.relname, con.conname;


-- ------------------------------------------------------------
-- § 5. Index
-- ------------------------------------------------------------
select tablename as "table", indexname as index, indexdef as definition
  from pg_indexes
 where schemaname = 'public'
 order by tablename, indexname;


-- ------------------------------------------------------------
-- § 6. Fonctions — LE POINT SENSIBLE
--     `refresh_order_total`, `enforce_order_transition`,
--     `notify_order_lifecycle`… existent en PLUSIEURS versions dans le
--     dépôt. Ceci donne celle qui tourne VRAIMENT.
-- ------------------------------------------------------------
select p.proname as fonction,
       pg_get_function_identity_arguments(p.oid) as arguments,
       pg_get_functiondef(p.oid) as source
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
 order by p.proname;


-- ------------------------------------------------------------
-- § 7. Triggers
-- ------------------------------------------------------------
select rel.relname as "table",
       tg.tgname as trigger,
       pg_get_triggerdef(tg.oid) as definition
  from pg_trigger tg
  join pg_class rel on rel.oid = tg.tgrelid
 where rel.relnamespace = 'public'::regnamespace
   and not tg.tgisinternal
 order by rel.relname, tg.tgname;


-- ------------------------------------------------------------
-- § 8. RLS : activée ou non, puis toutes les policies
-- ------------------------------------------------------------
select relname as "table",
       relrowsecurity as rls_active,
       relforcerowsecurity as rls_forcee
  from pg_class
 where relnamespace = 'public'::regnamespace
   and relkind = 'r'
 order by relname;

select schemaname, tablename as "table", policyname as policy,
       cmd as commande, roles,
       qual as "using",
       with_check as "with check"
  from pg_policies
 where schemaname in ('public', 'storage')
 order by schemaname, tablename, policyname;


-- ------------------------------------------------------------
-- § 9. Realtime : tables publiées
--     Une table absente d'ici = un écran qui ne se met jamais à jour tout
--     seul (plan de salle, journal des commandes, chat).
-- ------------------------------------------------------------
select pubname as publication, schemaname, tablename as "table"
  from pg_publication_tables
 where pubname = 'supabase_realtime'
 order by tablename;


-- ------------------------------------------------------------
-- § 10. Storage : buckets
-- ------------------------------------------------------------
select id, name, public as est_public, file_size_limit, allowed_mime_types
  from storage.buckets
 order by id;


-- ============================================================
-- § 11. CHECK-LIST DES PATCHS — « lequel est vraiment appliqué ? »
-- ------------------------------------------------------------
-- Le code applicatif lit plusieurs colonnes de façon DÉFENSIVE : sans le
-- patch, la fonctionnalité disparaît EN SILENCE, sans erreur. Ce relevé dit
-- en une requête ce qui est en place et ce qui manque.
-- ============================================================
with attendu(patch, objet, genre) as (values
  ('ajouts-a-valider.sql',        'order_items.item_status',                 'colonne'),
  ('ajouts-a-valider.sql',        'order_items.reject_reason',               'colonne'),
  ('order-item-client-note.sql',  'order_items.client_note',                 'colonne'),
  ('product-variants.sql',        'products.variants',                       'colonne'),
  ('product-supplements.sql',     'products.supplements',                    'colonne'),
  ('order-cancellation.sql',      'orders.cancel_reason',                    'colonne'),
  ('order-cancellation.sql',      'orders.cancelled_by',                     'colonne'),
  ('client-order-note.sql',       'orders.note',                             'colonne'),
  ('backoffice.sql',              'restaurants.is_active',                   'colonne'),
  ('backoffice.sql',              'restaurants.theme_locked',                'colonne'),
  ('restaurant-social-links.sql', 'restaurants.google_maps_url',             'colonne'),
  ('restaurant-gallery.sql',      'restaurants.gallery',                     'colonne'),
  ('assigned-tables.sql',         'server_restaurant_links.assigned_tables', 'colonne'),
  ('support-chat.sql',            'support_messages',                        'table'),
  ('support-chat-server.sql',     'support_messages.server_id',              'colonne'),
  ('backoffice.sql',              'is_admin',                                'fonction'),
  ('assigned-tables.sql',         'is_server_of_table',                      'fonction'),
  ('chat-server-visibility.sql',  'can_serve_thread',                        'fonction'),
  ('server-starts-chat.sql',      'server_open_thread',                      'fonction'),
  ('support-chat.sql',            'notify_support_message',                  'fonction'),
  ('serveur-mono-restaurant.sql', 'enforce_single_active_restaurant',        'fonction'),
  ('serveur-mono-restaurant.sql', 'links_single_active_restaurant',          'trigger')
)
select patch, genre, objet,
       case when present then 'OK — appliqué' else 'ABSENT' end as etat
  from (
    select a.patch, a.objet, a.genre,
           case a.genre
             when 'colonne' then exists (
               select 1 from information_schema.columns c
                where c.table_schema = 'public'
                  and c.table_name  = split_part(a.objet, '.', 1)
                  and c.column_name = split_part(a.objet, '.', 2))
             when 'table' then to_regclass('public.' || a.objet) is not null
             when 'fonction' then exists (
               select 1 from pg_proc p
                where p.pronamespace = 'public'::regnamespace
                  and p.proname = a.objet)
             when 'trigger' then exists (
               select 1 from pg_trigger t
                where not t.tgisinternal and t.tgname = a.objet)
           end as present
      from attendu a
  ) s
 order by present, patch, objet;
