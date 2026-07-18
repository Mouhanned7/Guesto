-- ============================================================
-- Avis « invité » : permettre de noter le restaurant SANS session.
-- Corrige l'erreur « Session impossible » à l'envoi d'un avis quand
-- les connexions anonymes Supabase sont désactivées.
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- Un avis sans compte n'a pas de client : la colonne devient nullable.
alter table ratings alter column client_id drop not null;

-- Insertion autorisée pour le rôle `anon` (clé publique, aucune session),
-- limitée au cas invité : pas de client, pas de commande, cible restaurant.
drop policy if exists "ratings : avis invité sans compte" on ratings;
create policy "ratings : avis invité sans compte" on ratings for insert to anon
  with check (client_id is null and order_id is null and target = 'restaurant');
