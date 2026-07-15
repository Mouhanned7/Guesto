-- ============================================================================
-- GUESTO — RÉINITIALISATION COMPLÈTE
-- Supprime tout ce que schema.sql + seed.sql ont créé, pour repartir de zéro.
-- À exécuter dans le SQL Editor, PUIS relancer schema.sql, PUIS seed.sql.
-- ⚠️ Détruit toutes les données du schéma public de ce projet.
--
-- Ordre important : le schéma public (restaurants, profiles…) doit tomber
-- AVANT la suppression des comptes auth, sinon les FK vers profiles bloquent.
-- ============================================================================

-- 1. Trigger sur auth.users (dépend d'une fonction du schéma public)
drop trigger if exists on_auth_user_created on auth.users;

-- 2. Tout le schéma public : tables, vues, enums, fonctions, triggers, index.
--    (Les tables disparaissent aussi de la publication Realtime.)
drop schema public cascade;
create schema public;

-- 3. Comptes de test seedés — plus aucune FK ne les retient maintenant
--    (les identités auth suivent en cascade)
delete from auth.users where email like '%@guesto.tn';

-- 4. Storage : objets, buckets et policies Guesto.
--    Les projets Supabase récents interdisent le SQL direct sur le Storage —
--    dans ce cas ce bloc affiche juste un avertissement, et vous supprimez les
--    buckets (s'ils existent) via Dashboard → Storage.
do $$ begin
  delete from storage.objects where bucket_id in ('product-media', 'restaurant-media', 'avatars', 'id-cards');
  delete from storage.buckets  where id        in ('product-media', 'restaurant-media', 'avatars', 'id-cards');
exception when others then
  raise notice 'Storage non modifiable en SQL (%) — supprimez les buckets via Dashboard → Storage.', sqlerrm;
end $$;

do $$ begin
  drop policy if exists "media produits : lecture publique"          on storage.objects;
  drop policy if exists "media produits : upload authentifié"        on storage.objects;
  drop policy if exists "id-cards : serveur upload dans son dossier" on storage.objects;
  drop policy if exists "id-cards : serveur lit son dossier"         on storage.objects;
exception when insufficient_privilege then
  raise notice 'Policies storage non supprimables ici — passez par Dashboard → Storage → Policies.';
end $$;

-- 5. Restaurer les droits standard Supabase sur le schéma public
grant usage  on schema public to postgres, anon, authenticated, service_role;
grant all    on schema public to postgres, service_role;
grant create on schema public to postgres;
alter default privileges in schema public grant all on tables    to postgres, anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to postgres, anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to postgres, anon, authenticated, service_role;

-- 6. Demander à l'API (PostgREST) de recharger le schéma
notify pgrst, 'reload schema';
