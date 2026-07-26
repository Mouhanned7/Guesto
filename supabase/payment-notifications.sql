-- ============================================================
-- Guesto — Demande d'encaissement (clic « Payer » du client)
-- ------------------------------------------------------------
-- Scénario bout-à-bout : le client clique « Payer » sur son téléphone
-- (espèces → ligne `payments` en `pending`, points → `succeeded` via RPC).
-- Le serveur doit en être PRÉVENU pour venir encaisser puis appuyer sur
-- « Confirmer le paiement » (served → paid, ce qui libère la table).
--
-- Ce patch ajoute :
--   1. notify_payment_request : à l'insertion d'un paiement, notification au
--      serveur de la commande (ou à tous les serveurs actifs si non assignée).
--   2. settle_cash_on_paid : quand le serveur confirme (status → paid), les
--      paiements espèces encore `pending` de la commande passent `succeeded`
--      — la donnée reflète l'encaissement réellement confirmé en salle.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- 1. ------------------------------------------------------------------
-- SECURITY DEFINER : l'écriture dans `notifications` doit passer outre la
-- RLS (le client qui paie n'a pas le droit d'écrire chez les serveurs).
create or replace function notify_payment_request()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_order  orders%rowtype;
  v_label  text;
begin
  select * into v_order from orders where id = new.order_id;
  if v_order.id is null then return new; end if;
  v_label := coalesce((select label from tables where id = v_order.table_id), '?');

  if new.provider = 'cash' and new.state = 'pending' then
    -- Espèces : le client attend le serveur pour encaisser.
    insert into notifications (profile_id, kind, title, body, meta)
    select s.sid, 'order',
           'Demande d''encaissement',
           'Table ' || v_label || ' · ' || trim(to_char(new.amount, 'FM999990.000'))
             || ' DT en espèces — confirmez le paiement',
           jsonb_build_object('order_id', v_order.id::text,
                              'table_id', v_order.table_id::text,
                              'payment_id', new.id::text)
      from (
        -- Serveur responsable de la commande, sinon tous les serveurs actifs.
        select v_order.server_id as sid where v_order.server_id is not null
        union
        select l.server_id from server_restaurant_links l
         where v_order.server_id is null
           and l.restaurant_id = v_order.restaurant_id
           and l.status = 'active'
      ) s;

  elsif new.state = 'succeeded' then
    -- Paiement déjà réglé (points / en ligne) : le serveur n'a plus qu'à
    -- confirmer pour libérer la table.
    insert into notifications (profile_id, kind, title, body, meta)
    select s.sid, 'order',
           'Commande payée',
           'Table ' || v_label || ' · ' || trim(to_char(new.amount, 'FM999990.000'))
             || ' DT réglés (' || new.provider || ') — confirmez pour libérer la table',
           jsonb_build_object('order_id', v_order.id::text,
                              'table_id', v_order.table_id::text,
                              'payment_id', new.id::text)
      from (
        select v_order.server_id as sid where v_order.server_id is not null
        union
        select l.server_id from server_restaurant_links l
         where v_order.server_id is null
           and l.restaurant_id = v_order.restaurant_id
           and l.status = 'active'
      ) s;
  end if;

  return new;
end $$;

drop trigger if exists payments_notify_request on payments;
create trigger payments_notify_request
  after insert on payments
  for each row execute function notify_payment_request();

-- 2. ------------------------------------------------------------------
-- Confirmation en salle : served → paid (bouton « Confirmer le paiement »
-- de l'App Serveur) règle les paiements espèces restés en attente.
create or replace function settle_cash_on_paid()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'paid' and old.status is distinct from 'paid' then
    update payments
       set state = 'succeeded', settled_at = now()
     where order_id = new.id and provider = 'cash' and state = 'pending';
  end if;
  return new;
end $$;

drop trigger if exists orders_settle_cash on orders;
create trigger orders_settle_cash
  after update of status on orders
  for each row execute function settle_cash_on_paid();
