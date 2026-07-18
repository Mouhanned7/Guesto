-- ============================================================
-- Avis produit sans compte : permettre à un client anonyme (ou sans
-- session) de laisser une note + un commentaire sur un plat.
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- Autorise l'insertion pour le rôle `anon` (clé publique) en avis invité :
-- pas de client_id rattaché. La lecture reste publique (déjà en place).
drop policy if exists "avis plats : invité sans compte" on product_reviews;
create policy "avis plats : invité sans compte" on product_reviews for insert to anon
  with check (client_id is null);

-- Autorise aussi un utilisateur connecté à écrire un avis rattaché à lui-même
-- OU en anonyme (client_id null) — la policy d'origine n'acceptait que
-- client_id = auth.uid().
drop policy if exists "avis plats : authentifié écrit" on product_reviews;
create policy "avis plats : authentifié écrit" on product_reviews for insert to authenticated
  with check (client_id is null or client_id = auth.uid());
