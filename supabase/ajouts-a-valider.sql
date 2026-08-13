-- ============================================================
-- Guesto — Les ajouts du CLIENT à une commande DÉJÀ CONFIRMÉE
-- passent par une VALIDATION du serveur.
-- ------------------------------------------------------------
-- Jusqu'ici (client-adds-to-open-order.sql), un produit ajouté par le client
-- après la confirmation rejoignait la commande directement — la cuisine
-- pouvait recevoir un article que personne n'avait validé en salle.
--
-- Désormais :
--   1. L'ajout du client sur une commande confirmée/en cuisine/servie est
--      marqué `pending` (à valider) — le serveur reçoit une notification.
--   2. Le serveur ACCEPTE → l'article rejoint la commande, MÊME état, même
--      addition ; le client est prévenu.
--   3. Le serveur REFUSE (avec motif) → l'article est marqué `rejected`,
--      sort du total, et le client reçoit une notification AVEC LA CAUSE.
--
-- Les ajouts faits PAR LE SERVEUR en salle restent immédiats (acceptés).
-- Le cycle des 6 statuts de commande n'est pas modifié.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- 1. État de l'article ------------------------------------------------------
alter table order_items
  add column if not exists item_status text not null default 'accepted'
    check (item_status in ('accepted', 'pending', 'rejected'));
alter table order_items
  add column if not exists reject_reason text;

-- 2. Total : les articles refusés n'entrent pas dans l'addition -------------
create or replace function refresh_order_total()
returns trigger language plpgsql security definer set search_path = public as $$
declare oid uuid := coalesce(new.order_id, old.order_id);
begin
  update orders set total_amount = coalesce(
    (select sum(unit_price * qty) from order_items
      where order_id = oid and item_status <> 'rejected'), 0)
  where id = oid;
  return null;
end $$;

-- 3. Ajout d'un CLIENT sur une commande déjà partie en salle → `pending` ----
--    (l'ajout du serveur actif du restaurant reste accepté d'office)
create or replace function flag_late_client_addition()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_status text; v_rid uuid;
begin
  select status, restaurant_id into v_status, v_rid
    from orders where id = new.order_id;
  if v_status in ('confirmed', 'preparing', 'served')
     and not is_active_server_of(v_rid) then
    new.item_status := 'pending';
  end if;
  return new;
end $$;

drop trigger if exists order_items_flag_late_addition on order_items;
create trigger order_items_flag_late_addition
  before insert on order_items
  for each row execute function flag_late_client_addition();

-- 4. Notification au SERVEUR : un ajout attend sa validation ----------------
create or replace function notify_pending_addition()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_server uuid; v_rid uuid; v_num int; v_table text; v_body text;
begin
  if new.item_status <> 'pending' then return null; end if;

  select o.server_id, o.restaurant_id, o.order_number, t.label
    into v_server, v_rid, v_num, v_table
    from orders o left join tables t on t.id = o.table_id
   where o.id = new.order_id;

  v_body := new.qty || '× ' || new.product_name ||
            ' — Table ' || coalesce(replace(v_table, 'T', ''), '?') ||
            coalesce(' · #' || v_num, '') ||
            '. Acceptez ou refusez depuis la commande.';

  if v_server is not null then
    insert into notifications (profile_id, kind, title, body, meta)
    values (v_server, 'order', 'Ajout à valider 🛎', v_body,
            jsonb_build_object('order_id', new.order_id::text));
  else
    -- Commande sans serveur assigné : tous les serveurs actifs du restaurant.
    insert into notifications (profile_id, kind, title, body, meta)
    select l.server_id, 'order', 'Ajout à valider 🛎', v_body,
           jsonb_build_object('order_id', new.order_id::text)
      from server_restaurant_links l
     where l.restaurant_id = v_rid and l.status = 'active';
  end if;
  return null;
end $$;

drop trigger if exists order_items_notify_pending on order_items;
create trigger order_items_notify_pending
  after insert on order_items
  for each row execute function notify_pending_addition();

-- 5. Notification au CLIENT : décision du serveur (avec la cause si refus) --
create or replace function notify_addition_decision()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_client uuid;
begin
  if old.item_status <> 'pending' or new.item_status = 'pending' then
    return null;
  end if;

  -- Le convive qui a demandé l'article, sinon le créateur de la commande.
  select coalesce(
    (select client_id from order_participants where id = new.participant_id),
    (select created_by from orders where id = new.order_id)
  ) into v_client;
  if v_client is null then return null; end if;

  if new.item_status = 'accepted' then
    insert into notifications (profile_id, kind, title, body, meta)
    values (v_client, 'order', 'Ajout validé ✔',
            new.qty || '× ' || new.product_name || ' a rejoint votre commande.',
            jsonb_build_object('order_id', new.order_id::text));
  else
    insert into notifications (profile_id, kind, title, body, meta)
    values (v_client, 'order', 'Ajout refusé',
            new.qty || '× ' || new.product_name || ' n''a pas pu être ajouté' ||
            coalesce(' : ' || nullif(trim(new.reject_reason), ''), '') || '.',
            jsonb_build_object('order_id', new.order_id::text));
  end if;
  return null;
end $$;

drop trigger if exists order_items_notify_decision on order_items;
create trigger order_items_notify_decision
  after update of item_status on order_items
  for each row execute function notify_addition_decision();

-- 6. RLS : le serveur actif du restaurant décide (accepter / refuser) -------
drop policy if exists "items : serveur décide des ajouts" on order_items;
create policy "items : serveur décide des ajouts"
  on order_items for update
  using (
    exists (select 1 from orders o
             where o.id = order_id and is_active_server_of(o.restaurant_id))
  )
  with check (
    exists (select 1 from orders o
             where o.id = order_id and is_active_server_of(o.restaurant_id))
  );

-- Vérification :
--   select column_name from information_schema.columns
--    where table_name = 'order_items' and column_name in ('item_status','reject_reason');
