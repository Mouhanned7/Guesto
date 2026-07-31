-- ============================================================
-- Guesto — Le SERVEUR ouvre lui-même une commande
-- ------------------------------------------------------------
-- Cas réel : un client commande de vive voix, ou n'a pas de téléphone / n'a
-- pas scanné le QR. Le serveur doit pouvoir saisir la commande à sa place.
--
-- Jusqu'ici, seule la policy « orders : client crée sa sélection » existait :
-- un serveur ne pouvait QUE compléter une commande déjà ouverte par un client.
--
-- Choix du statut à la création : `pending_confirmation`, PAS `confirmed`.
-- La règle « aucune commande n'atteint la cuisine sans confirmation du
-- serveur » reste donc entière — le serveur saisit, puis confirme
-- explicitement, exactement comme pour une commande venue de l'App Client.
-- C'est aussi ce statut qui autorise déjà l'ajout d'articles par le serveur
-- (cf. server-add-items.sql).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

drop policy if exists "orders : serveur ouvre une commande" on orders;
create policy "orders : serveur ouvre une commande" on orders for insert
  with check (
    -- Serveur actif du restaurant concerné…
    is_active_server_of(restaurant_id)
    -- …qui s'assigne la commande (il en devient responsable)…
    and server_id = auth.uid()
    -- …et ne peut PAS l'injecter directement en cuisine.
    and status = 'pending_confirmation'
  );

-- Vérification :
--   select polname from pg_policy
--    where polrelid = 'orders'::regclass
--      and polname like '%serveur%';
