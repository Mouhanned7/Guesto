-- ============================================================
-- Guesto — LE SERVEUR CORRIGE UNE COMMANDE DÉJÀ PARTIE
-- ------------------------------------------------------------
-- `server-add-items.sql` autorise le serveur à AJOUTER des produits tant que
-- la commande n'est pas terminale (pending_confirmation, confirmed,
-- preparing). Il ne peut ni corriger une quantité, ni retirer une ligne : la
-- seule issue à une erreur de saisie repérée après l'envoi était d'annuler
-- toute la commande et de la ressaisir.
--
-- Ces deux policies referment l'asymétrie : qui peut ajouter peut corriger.
--
-- ⚠️ CE QUE CELA IMPLIQUE : un ticket déjà en cuisine devient modifiable
-- depuis la salle. C'est un choix d'exploitation, pas un oubli — la cuisine
-- peut avoir commencé le plat qu'on retire. L'app serveur le dit avant de
-- laisser modifier une commande confirmée ; à la maison de décider si son
-- équipe s'en sert.
--
-- La fenêtre reste FERMÉE à `served`, `paid` et `cancelled` : après « Prête »
-- l'addition est présentée, la retoucher serait un litige.
--
-- Le trigger `order_items_refresh_total` recalcule `orders.total_amount` sur
-- update comme sur delete — rien à ajouter de ce côté.
--
-- PRÉREQUIS : server-add-items.sql (pour la cohérence, pas techniquement).
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

drop policy if exists "items : serveur du resto modifie" on order_items;
create policy "items : serveur du resto modifie"
  on order_items for update
  using (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_active_server_of(o.restaurant_id)
        and o.status in ('pending_confirmation', 'confirmed', 'preparing')
    )
  )
  with check (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_active_server_of(o.restaurant_id)
        and o.status in ('pending_confirmation', 'confirmed', 'preparing')
    )
  );

drop policy if exists "items : serveur du resto retire" on order_items;
create policy "items : serveur du resto retire"
  on order_items for delete
  using (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_active_server_of(o.restaurant_id)
        and o.status in ('pending_confirmation', 'confirmed', 'preparing')
    )
  );

-- ============================================================
-- Vérification
-- ============================================================
--   -- Les deux policies sont-elles là ?
--   select policyname, cmd from pg_policies
--    where tablename = 'order_items'
--      and policyname like 'items : serveur du resto%'
--    order by policyname;
--
--   -- Le total suit-il ? (à lancer après avoir corrigé une quantité)
--   select o.order_number, o.status, o.total_amount,
--          (select sum(i.qty * i.unit_price) from order_items i where i.order_id = o.id) as recalcul
--     from orders o where o.id = '<uuid commande>';
-- ============================================================
