-- ============================================================================
-- Guesto — ROLLBACK des 3 scripts « confirmation des articles ajoutés »
-- ----------------------------------------------------------------------------
-- Annule, dans l'ordre inverse, les 3 scripts listés dans le README app_serveur :
--   1. order-items-added-notification.sql  (notify_order_items_added)
--   2. server-confirm-new-items.sql        (colonnes + triggers + RPC + vue)
--   3. server-client-modify-items.sql      (policies UPDATE/DELETE élargies)
--
-- Couvre aussi block-modifications-after-served.sql au cas où il aurait été
-- exécuté (tous les DROP sont « if exists » → sans effet sinon).
--
-- ⚠️ CE QUI N'EST **PAS** SUPPRIMÉ (volontairement) :
--   • Les order_items eux-mêmes. Les articles que les clients ont ajoutés
--     après confirmation restent dans leurs commandes — ils perdent seulement
--     leur drapeau « en attente ». Rien n'est facturé en moins.
--   • Les policies pré-existantes « items : serveur du resto ajoute »
--     (server-add-items.sql) et « items : client complète sa commande en cours »
--     (client-adds-to-open-order.sql) : elles sont antérieures aux 3 scripts.
--
-- À exécuter dans Supabase → SQL Editor. Idempotent, rejouable sans risque.
-- ============================================================================

begin;

-- ---------------------------------------------------------------------------
-- 1. TRIGGERS  (en premier : ils dépendent des fonctions supprimées en §3)
-- ---------------------------------------------------------------------------
drop trigger if exists order_items_notify_added            on order_items;  -- script 1
drop trigger if exists order_items_mark_pending_confirm    on order_items;  -- script 2
drop trigger if exists order_items_notify_pending_confirm  on order_items;  -- script 2

-- ---------------------------------------------------------------------------
-- 2. VUE  (avant les colonnes : elle référence added_after_confirmation)
-- ---------------------------------------------------------------------------
drop view if exists pending_server_confirm_items;

-- ---------------------------------------------------------------------------
-- 3. FONCTIONS
-- ---------------------------------------------------------------------------
drop function if exists notify_order_items_added();
drop function if exists mark_new_items_pending_confirm();
drop function if exists notify_new_items_for_server_confirm();
drop function if exists server_confirm_new_items(uuid, uuid[]);
drop function if exists server_reject_new_items(uuid, uuid[]);

-- Issues de block-modifications-after-served.sql (probablement jamais exécuté)
drop function if exists assert_order_not_served(uuid);
drop function if exists server_add_items_to_order(uuid, jsonb);

-- ---------------------------------------------------------------------------
-- 4. INDEX PARTIEL puis COLONNES
-- ---------------------------------------------------------------------------
drop index if exists idx_order_items_pending_confirm;

alter table order_items
  drop column if exists pending_server_confirm,
  drop column if exists added_after_confirmation;

-- ---------------------------------------------------------------------------
-- 5. POLICIES RLS — retour à l'état schema.sql
-- ---------------------------------------------------------------------------

-- 5.a Policies serveur créées par server-client-modify-items.sql : elles
--     n'existaient pas auparavant → simple suppression.
drop policy if exists "items : serveur du resto modifie"  on order_items;
drop policy if exists "items : serveur du resto supprime" on order_items;

-- 5.b Policy client : elle EXISTAIT avant, mais a été élargie. On la restaure
--     à l'identique de schema.sql (selection + pending_confirmation seulement).
drop policy if exists "items : membres gèrent tant que sélection" on order_items;
create policy "items : membres gèrent tant que sélection"
  on order_items for all
  using (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_order_member(o.id)
        and o.status in ('selection', 'pending_confirmation')
    )
  )
  with check (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_order_member(o.id)
        and o.status in ('selection', 'pending_confirmation')
    )
  );

-- ---------------------------------------------------------------------------
-- 6. NOTIFICATIONS GÉNÉRÉES  (optionnel — décommenter si tu veux les purger)
--    Elles pointent vers un flux qui n'existe plus : le serveur qui tape
--    dessus dans l'app arrivera sur un écran sans action possible.
-- ---------------------------------------------------------------------------
-- delete from notifications
--  where meta->>'kind' in ('items_added', 'items_pending_confirm');

commit;

-- ============================================================================
-- VÉRIFICATIONS (à lancer séparément après le commit)
-- ============================================================================

-- Aucune ligne attendue : colonnes bien supprimées
--   select column_name from information_schema.columns
--    where table_name = 'order_items'
--      and column_name in ('pending_server_confirm', 'added_after_confirmation');

-- Aucune ligne attendue : fonctions bien supprimées
--   select proname from pg_proc
--    where proname in ('notify_order_items_added', 'mark_new_items_pending_confirm',
--                      'notify_new_items_for_server_confirm', 'server_confirm_new_items',
--                      'server_reject_new_items', 'assert_order_not_served',
--                      'server_add_items_to_order');

-- Aucune ligne attendue : triggers bien supprimés
--   select tgname from pg_trigger
--    where tgrelid = 'order_items'::regclass and not tgisinternal
--      and tgname in ('order_items_notify_added', 'order_items_mark_pending_confirm',
--                     'order_items_notify_pending_confirm');

-- Doit rester exactement : « items : membres gèrent tant que sélection »,
-- « items : membres lisent », « items : staff lit »,
-- « items : serveur du resto ajoute », « items : client complète sa commande en cours »
--   select polname, polcmd from pg_policy
--    where polrelid = 'order_items'::regclass order by polname;
