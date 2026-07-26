-- ============================================================
-- Guesto — Tables assignées : chaque serveur ne voit que SES tables
-- ------------------------------------------------------------
-- `server_restaurant_links.assigned_tables` (uuid[]) porte les tables confiées
-- à un serveur par le back-office.
--
--   • tableau VIDE  → aucune restriction : le serveur couvre toute la salle.
--   • tableau REMPLI → il ne voit que ces tables (commandes + plan de salle).
--
-- Deux serveurs PEUVENT partager la même table : l'appartenance d'une table à
-- plusieurs `assigned_tables` est parfaitement valide — rien n'impose
-- l'exclusivité, ni ici ni dans les policies.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Le serveur est-il en charge de cette table ?
--    (lien actif sur le restaurant ET table assignée, ou aucune assignation)
-- ------------------------------------------------------------
create or replace function is_server_of_table(p_table uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1
      from server_restaurant_links l
      join tables t on t.id = p_table
     where l.server_id = auth.uid()
       and l.status = 'active'
       and l.restaurant_id = t.restaurant_id
       and (
         l.assigned_tables is null
         or cardinality(l.assigned_tables) = 0   -- aucune restriction
         or p_table = any (l.assigned_tables)    -- table partagée = OK
       )
  );
$$;

-- ------------------------------------------------------------
-- 2. Notifications de commande ciblées sur les serveurs de LA table
--    (remplace l'envoi à tous les serveurs actifs du restaurant).
--    Si plusieurs serveurs partagent la table, ils sont tous prévenus.
-- ------------------------------------------------------------
create or replace function notify_order_lifecycle()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  -- Nouvelle commande envoyée → serveurs EN CHARGE DE CETTE TABLE.
  if new.status = 'pending_confirmation'
     and old.status is distinct from 'pending_confirmation' then
    insert into notifications (profile_id, kind, title, body, meta)
    select l.server_id, 'order',
           'Nouvelle commande',
           'Table ' || coalesce((select label from tables where id = new.table_id), '?')
             || ' · en attente de confirmation',
           jsonb_build_object('order_id', new.id::text, 'table_id', new.table_id::text)
      from server_restaurant_links l
     where l.restaurant_id = new.restaurant_id
       and l.status = 'active'
       and (
         l.assigned_tables is null
         or cardinality(l.assigned_tables) = 0
         or new.table_id = any (l.assigned_tables)
       );
  end if;

  -- Commande confirmée → propriétaire du restaurant (back-office).
  if new.status = 'confirmed'
     and old.status is distinct from 'confirmed' then
    insert into notifications (profile_id, kind, title, body, meta)
    select r.owner_id, 'order',
           'Commande confirmée',
           'Commande #' || coalesce(new.order_number::text, '—')
             || ' envoyée en cuisine',
           jsonb_build_object('order_id', new.id::text, 'table_id', new.table_id::text)
      from restaurants r where r.id = new.restaurant_id;
  end if;

  return new;
end $$;

drop trigger if exists orders_notify_lifecycle on orders;
create trigger orders_notify_lifecycle
  after update of status on orders
  for each row execute function notify_order_lifecycle();

-- ------------------------------------------------------------
-- 3. Demandes d'encaissement ciblées de la même façon
--    (cf. supabase/payment-notifications.sql).
-- ------------------------------------------------------------
create or replace function notify_payment_request()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_order  orders%rowtype;
  v_label  text;
  v_title  text;
  v_body   text;
begin
  select * into v_order from orders where id = new.order_id;
  if v_order.id is null then return new; end if;
  v_label := coalesce((select label from tables where id = v_order.table_id), '?');

  if new.provider = 'cash' and new.state = 'pending' then
    v_title := 'Demande d''encaissement';
    v_body  := 'Table ' || v_label || ' · ' || trim(to_char(new.amount, 'FM999990.000'))
               || ' DT en espèces — confirmez le paiement';
  elsif new.state = 'succeeded' then
    v_title := 'Commande payée';
    v_body  := 'Table ' || v_label || ' · ' || trim(to_char(new.amount, 'FM999990.000'))
               || ' DT réglés (' || new.provider || ') — confirmez pour libérer la table';
  else
    return new;
  end if;

  insert into notifications (profile_id, kind, title, body, meta)
  select s.sid, 'order', v_title, v_body,
         jsonb_build_object('order_id', v_order.id::text,
                            'table_id', v_order.table_id::text,
                            'payment_id', new.id::text)
    from (
      -- Serveur responsable de la commande, sinon TOUS les serveurs en charge
      -- de la table (plusieurs serveurs peuvent la partager).
      select v_order.server_id as sid where v_order.server_id is not null
      union
      select l.server_id
        from server_restaurant_links l
       where v_order.server_id is null
         and l.restaurant_id = v_order.restaurant_id
         and l.status = 'active'
         and (
           l.assigned_tables is null
           or cardinality(l.assigned_tables) = 0
           or v_order.table_id = any (l.assigned_tables)
         )
    ) s;

  return new;
end $$;

drop trigger if exists payments_notify_request on payments;
create trigger payments_notify_request
  after insert on payments
  for each row execute function notify_payment_request();

-- ------------------------------------------------------------
-- 4. Realtime sur `servers` : l'App Serveur voit la décision de vérification
--    sans attendre son rafraîchissement périodique.
-- ------------------------------------------------------------
do $$ begin
  alter publication supabase_realtime add table servers;
exception when duplicate_object then
  raise notice 'Table servers déjà publiée en Realtime — ignoré.';
end $$;
