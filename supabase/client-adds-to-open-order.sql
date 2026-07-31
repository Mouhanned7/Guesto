-- ============================================================
-- Guesto — Le client complète une commande DÉJÀ EN COURS
-- ------------------------------------------------------------
-- Cas réel : la commande est confirmée (ou déjà servie), le client n'a pas
-- encore payé, et il veut ajouter un dessert ou un café. Ces produits doivent
-- rejoindre LA MÊME commande — donc la même addition, la même table, le même
-- serveur — au lieu d'ouvrir une seconde commande en parallèle.
--
-- Jusqu'ici, la policy « items : membres gèrent tant que sélection » limitait
-- le client aux statuts `selection` et `pending_confirmation` : passé la
-- confirmation du serveur, tout ajout était refusé.
--
-- INSERT UNIQUEMENT : une fois la commande partie en cuisine, le client ne
-- peut plus modifier ni supprimer ce qui a été envoyé — il ne fait qu'ajouter.
-- Rien n'est ouvert après paiement (`paid`) ni sur une commande annulée.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

drop policy if exists "items : client complète sa commande en cours" on order_items;
create policy "items : client complète sa commande en cours"
  on order_items for insert
  with check (
    exists (
      select 1 from orders o
       where o.id = order_id
         and is_order_member(o.id)
         -- Commande vivante et NON réglée : le client peut encore commander.
         and o.status in ('confirmed', 'preparing', 'served')
    )
  );

-- Vérification :
--   select polname from pg_policy
--    where polrelid = 'order_items'::regclass;
