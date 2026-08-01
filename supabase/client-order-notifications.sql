-- ============================================================
-- Guesto — Le CLIENT suit l'état de sa commande
-- ------------------------------------------------------------
-- `notify_order_lifecycle` (order-notifications.sql) prévient déjà le SERVEUR
-- (nouvelle commande) et l'OWNER (commande confirmée). Le client, lui, ne
-- recevait rien : il devait garder l'écran ouvert pour savoir où en était sa
-- commande.
--
-- Ce patch insère une notification pour `orders.created_by` à CHAQUE étape du
-- cycle de vie. Ces lignes sont ensuite converties en push OneSignal par
-- l'Edge Function `push-notification` (webhook sur `notifications`).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create or replace function notify_client_order_status()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_title text;
  v_body  text;
  v_num   text := coalesce(new.order_number::text, '');
begin
  -- Rien à annoncer si le statut n'a pas bougé, ou sans client identifié
  -- (commande saisie directement par le serveur).
  if new.status is not distinct from old.status or new.created_by is null then
    return new;
  end if;

  case new.status
    when 'confirmed' then
      v_title := 'Commande confirmée ✔';
      v_body  := 'Votre serveur a validé la commande' ||
                 case when v_num = '' then '' else ' #' || v_num end ||
                 ' — elle part en cuisine.';
    when 'preparing' then
      v_title := 'En préparation 👨‍🍳';
      v_body  := 'La cuisine prépare votre commande.';
    when 'served' then
      v_title := 'Bon appétit !';
      v_body  := 'Votre commande est servie. Vous pourrez régler quand vous le souhaitez.';
    when 'paid' then
      v_title := 'Paiement confirmé';
      -- Programme de points en préparation : pas de promesse de crédit.
      v_body  := 'Merci de votre visite et à très bientôt !';
    when 'cancelled' then
      v_title := 'Commande annulée';
      v_body  := 'Votre commande a été annulée. Rapprochez-vous de votre serveur.';
    else
      return new; -- 'selection' / 'pending_confirmation' : pas d'alerte client
  end case;

  insert into notifications (profile_id, kind, title, body, meta)
  values (
    new.created_by,
    'order',
    v_title,
    v_body,
    jsonb_build_object(
      'order_id', new.id::text,
      'table_id', new.table_id::text,
      'status',   new.status::text,
      'audience', 'client'
    )
  );

  return new;
end $$;

drop trigger if exists orders_notify_client on orders;
create trigger orders_notify_client
  after update of status on orders
  for each row execute function notify_client_order_status();
