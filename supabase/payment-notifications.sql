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
  v_order   orders%rowtype;
  v_label   text;
  v_amount  text;
  v_title   text;
  v_body    text;
begin
  select * into v_order from orders where id = new.order_id;
  if v_order.id is null then return new; end if;
  v_label  := coalesce((select label from tables where id = v_order.table_id), '?');
  v_amount := trim(to_char(new.amount, 'FM999990.000'));

  if new.provider = 'cash' and new.state = 'pending' then
    -- Espèces : le client attend qu'on vienne encaisser.
    v_title := 'Demande d''encaissement';
    v_body  := 'Table ' || v_label || ' · ' || v_amount
               || ' DT en espèces — confirmez le paiement';
  elsif new.state = 'succeeded' then
    -- Déjà réglé (points / en ligne) : il ne reste qu'à clôturer la table.
    v_title := 'Commande payée';
    v_body  := 'Table ' || v_label || ' · ' || v_amount || ' DT réglés ('
               || new.provider || ') — confirmez pour libérer la table';
  else
    return new;
  end if;

  -- Destinataires : le SERVEUR (pour encaisser en salle) ET le PROPRIÉTAIRE
  -- (back-office), qui doit voir tomber les encaissements en direct et peut
  -- lui aussi confirmer. `union` dédoublonne si l'owner est aussi serveur.
  insert into notifications (profile_id, kind, title, body, meta)
  select r.pid, 'order', v_title, v_body,
         jsonb_build_object('order_id',   v_order.id::text,
                            'table_id',   v_order.table_id::text,
                            'payment_id', new.id::text,
                            'kind',       'payment')
    from (
      -- Serveur responsable de la commande…
      select v_order.server_id as pid where v_order.server_id is not null
      union
      -- …sinon tous les serveurs actifs du restaurant.
      select l.server_id from server_restaurant_links l
       where v_order.server_id is null
         and l.restaurant_id = v_order.restaurant_id
         and l.status = 'active'
      union
      -- Propriétaire du restaurant (back-office).
      select res.owner_id from restaurants res
       where res.id = v_order.restaurant_id
    ) r
   where r.pid is not null;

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
